#!/usr/bin/env bash
# ==============================================================================
# Script: infra/deploy.sh
# Muc dich: Validate va trien khai tron bo 2 CloudFormation Stacks bang 1 lenh
#           cho do an Automated Incident Remediation (Stack 1 -> Stack 2)
# Tac gia:  Le Thi Hong Thao - 24110327 (SV2)
# Region:   us-east-1 (tuan thu AWS Learner Lab: chi dung us-east-1 / us-west-2)
#
# Cach chay (tren AWS CloudShell hoac may da cau hinh AWS CLI):
#   chmod +x infra/deploy.sh
#   ./infra/deploy.sh
#
# Tuy chon ghi de bien moi truong (neu can):
#   ENABLE_DETAILED_MONITORING=true ./infra/deploy.sh
#   OWNER_TAG="24110021-NguyenHuuHuynh" INSTANCE_TYPE="t3.micro" ./infra/deploy.sh
# ==============================================================================

set -euo pipefail

# Tat pager cua AWS CLI v2 de script khong bi dung cho nhan 'q'
export AWS_PAGER=""

# ------------------------------------------------------------------------------
# 1. Xac dinh duong dan repo & kiem tra Region / AWS Account ID
# ------------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CFN_DIR="${SCRIPT_DIR}/cloudformation"
STACK1_TEMPLATE="${CFN_DIR}/01-compute-security-storage.yaml"
STACK2_TEMPLATE="${CFN_DIR}/02-monitoring-automation.yaml"

STACK1_NAME="auto-remediation-core"
STACK2_NAME="auto-remediation-monitoring"

REGION="${AWS_REGION:-us-east-1}"
if [[ "$REGION" != "us-east-1" && "$REGION" != "us-west-2" ]]; then
  echo "[ERROR] Region '${REGION}' khong duoc phep tren AWS Learner Lab (chi dung us-east-1 hoac us-west-2)." >&2
  exit 1
fi

ACCOUNT_ID="$(aws sts get-caller-identity --query 'Account' --output text)"
if [[ -z "$ACCOUNT_ID" ]]; then
  echo "[ERROR] Khong lay duoc AWS Account ID. Kiem tra lai phien AWS Learner Lab / credentials." >&2
  exit 1
fi

PROJECT_TAG="${PROJECT_TAG:-aws-auto-incident-remediation}"
if [[ -z "${OWNER_TAG:-}" ]]; then
  case "$ACCOUNT_ID" in
    381492048733) OWNER_TAG="24110021-NguyenHuuHuynh" ;;
    452263576120) OWNER_TAG="24110327-LeThiHongThao" ;;
    *)            OWNER_TAG="24110327-LeThiHongThao" ;;
  esac
fi

ALERT_EMAIL_SV1="${ALERT_EMAIL_SV1:-24110021@student.hcmute.edu.vn}"
ALERT_EMAIL_SV2="${ALERT_EMAIL_SV2:-24110327@student.hcmute.edu.vn}"
ENABLE_DETAILED_MONITORING="${ENABLE_DETAILED_MONITORING:-false}"
INSTANCE_TYPE="${INSTANCE_TYPE:-t3.micro}"

if [[ -z "${VPC_ID:-}" ]]; then
  VPC_ID="$(aws ec2 describe-vpcs \
    --region "$REGION" \
    --filters Name=is-default,Values=true \
    --query 'Vpcs[0].VpcId' \
    --output text)"
fi
if [[ -z "$VPC_ID" || "$VPC_ID" == "None" ]]; then
  echo "[ERROR] Khong tim thay Default VPC trong region ${REGION}. Truyen bien VPC_ID=<vpc-xxx> de chay." >&2
  exit 1
fi

echo "======================================================================"
echo "  DEPLOY INFRASTRUCTURE (IaC) - AWS AUTO INCIDENT REMEDIATION"
echo "  Time (UTC) : $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
echo "  Account ID : ${ACCOUNT_ID}"
echo "  Region     : ${REGION}"
echo "  VPC ID     : ${VPC_ID}"
echo "  Tags       : Project=${PROJECT_TAG}, Owner=${OWNER_TAG}"
echo "  EC2 Config : InstanceType=${INSTANCE_TYPE}, DetailedMonitoring=${ENABLE_DETAILED_MONITORING}"
echo "======================================================================"

# Kiem tra ton tai cua ca 2 file template
for tpl in "$STACK1_TEMPLATE" "$STACK2_TEMPLATE"; do
  if [[ ! -f "$tpl" ]]; then
    echo "[ERROR] Khong tim thay template: ${tpl}" >&2
    echo "        Hay chay 'git pull' de dong bo du ca Stack 1 va Stack 2 truoc khi deploy." >&2
    exit 1
  fi
done

# ------------------------------------------------------------------------------
# 2. Validate cu phap ca 2 CloudFormation Templates
# ------------------------------------------------------------------------------
echo ""
echo "[1/4] Validate CloudFormation templates..."
aws cloudformation validate-template \
  --region "$REGION" \
  --template-body "file://${STACK1_TEMPLATE}" >/dev/null
echo "      -> PASS: $(basename "$STACK1_TEMPLATE")"

aws cloudformation validate-template \
  --region "$REGION" \
  --template-body "file://${STACK2_TEMPLATE}" >/dev/null
echo "      -> PASS: $(basename "$STACK2_TEMPLATE")"

# ------------------------------------------------------------------------------
# 3. Deploy Stack 1: auto-remediation-core (SG, EC2, Param Store, S3, SNS, Logs)
# ------------------------------------------------------------------------------
echo ""
echo "[2/4] Deploying Stack 1: ${STACK1_NAME}..."
aws cloudformation deploy \
  --region "$REGION" \
  --stack-name "$STACK1_NAME" \
  --template-file "$STACK1_TEMPLATE" \
  --no-fail-on-empty-changeset \
  --parameter-overrides \
    "ProjectTag=${PROJECT_TAG}" \
    "OwnerTag=${OWNER_TAG}" \
    "VpcId=${VPC_ID}" \
    "AlertEmailSV1=${ALERT_EMAIL_SV1}" \
    "AlertEmailSV2=${ALERT_EMAIL_SV2}" \
    "EnableDetailedMonitoring=${ENABLE_DETAILED_MONITORING}" \
    "InstanceType=${INSTANCE_TYPE}" \
  --tags \
    "Project=${PROJECT_TAG}" \
    "Owner=${OWNER_TAG}"

echo "      -> Stack 1 (${STACK1_NAME}) hoan tat!"

# ------------------------------------------------------------------------------
# 4. Deploy Stack 2: auto-remediation-monitoring (Docs, Alarms, Rules, Dashboard)
# ------------------------------------------------------------------------------
echo ""
echo "[3/4] Deploying Stack 2: ${STACK2_NAME}..."
aws cloudformation deploy \
  --region "$REGION" \
  --stack-name "$STACK2_NAME" \
  --template-file "$STACK2_TEMPLATE" \
  --no-fail-on-empty-changeset \
  --parameter-overrides \
    "CoreStackName=${STACK1_NAME}" \
    "ProjectTag=${PROJECT_TAG}" \
    "OwnerTag=${OWNER_TAG}" \
  --tags \
    "Project=${PROJECT_TAG}" \
    "Owner=${OWNER_TAG}"

echo "      -> Stack 2 (${STACK2_NAME}) hoan tat!"

# ------------------------------------------------------------------------------
# 5. In ra Outputs quan trong (WebUrl, DashboardUrl, InstanceId, Bucket, SNS)
# ------------------------------------------------------------------------------
echo ""
echo "[4/4] Tong hop Outputs sau khi deploy:"

get_output() {
  local stack_name="$1"
  local output_key="$2"
  aws cloudformation describe-stacks \
    --region "$REGION" \
    --stack-name "$stack_name" \
    --query "Stacks[0].Outputs[?OutputKey=='${output_key}'].OutputValue" \
    --output text 2>/dev/null || echo "N/A"
}

INSTANCE_ID="$(get_output "$STACK1_NAME" "InstanceId")"
WEB_URL="$(get_output "$STACK1_NAME" "WebUrl")"
SNS_TOPIC_ARN="$(get_output "$STACK1_NAME" "SNSTopicArn")"
S3_BUCKET="$(get_output "$STACK1_NAME" "OutputS3BucketName")"
DASHBOARD_URL="$(get_output "$STACK2_NAME" "DashboardUrl")"

echo "======================================================================"
echo "  DEPLOY THANH CONG 100%!"
echo "  Instance ID   : ${INSTANCE_ID}"
echo "  Web URL       : ${WEB_URL}"
echo "  SNS Topic ARN : ${SNS_TOPIC_ARN}"
echo "  S3 Log Bucket : ${S3_BUCKET}"
echo "  Dashboard URL : ${DASHBOARD_URL}"
echo ""
echo "  Luu y:"
echo "  1. Mo hop thu ${ALERT_EMAIL_SV1} & ${ALERT_EMAIL_SV2} va bam 'Confirm subscription'."
echo "  2. Cho ~2-3 phut de EC2 UserData cai xong nginx + CloudWatch Agent."
echo "======================================================================"
