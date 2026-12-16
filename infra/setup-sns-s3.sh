#!/usr/bin/env bash
# ==============================================================================
# Script: infra/setup-sns-s3.sh
# Muc dich: Khoi tao ha tang SNS Topic & S3 Output Bucket chuan hoa cho do an
#           Automated Incident Remediation with CloudWatch Alarm & SSM Automation
# Tac gia:  Le Thi Hong Thao - 24110327 (SV2)
# Region:   us-east-1 (tuan thu AWS Learner Lab: chi dung us-east-1 / us-west-2)
#
# Cach chay (tren AWS CloudShell hoac may da cau hinh AWS CLI):
#   chmod +x infra/setup-sns-s3.sh
#   ./infra/setup-sns-s3.sh
#
# Tuy chon ghi de bien moi truong (neu can):
#   OWNER_TAG="24110021-NguyenHuuHuynh" \
#   EMAIL_SV1="24110021@student.hcmute.edu.vn" \
#   EMAIL_SV2="24110327@student.hcmute.edu.vn" \
#   ./infra/setup-sns-s3.sh
# ==============================================================================

set -euo pipefail

# Tat pager cua AWS CLI v2 de script khong bi dung cho nhan 'q'
export AWS_PAGER=""

# ------------------------------------------------------------------------------
# 1. Cau hinh tham so & tu dong nhan Account ID qua STS
# ------------------------------------------------------------------------------
REGION="${AWS_REGION:-us-east-1}"
if [[ "$REGION" != "us-east-1" && "$REGION" != "us-west-2" ]]; then
  echo "[ERROR] Region '$REGION' khong duoc phep tren AWS Learner Lab (chi dung us-east-1 hoac us-west-2)." >&2
  exit 1
fi

ACCOUNT_ID="$(aws sts get-caller-identity --query 'Account' --output text)"
if [[ -z "$ACCOUNT_ID" ]]; then
  echo "[ERROR] Khong lay duoc AWS Account ID. Kiem tra lai phien AWS Learner Lab / credentials." >&2
  exit 1
fi

PROJECT_TAG="aws-auto-incident-remediation"

# Tu dong gan tag Owner theo Account ID cua 2 thanh vien (van cho phep ghi de qua bien OWNER_TAG)
if [[ -z "${OWNER_TAG:-}" ]]; then
  case "$ACCOUNT_ID" in
    381492048733) OWNER_TAG="24110021-NguyenHuuHuynh" ;;
    452263576120) OWNER_TAG="24110327-LeThiHongThao" ;;
    *)            OWNER_TAG="24110327-LeThiHongThao" ;;
  esac
fi

TOPIC_NAME="remediation-alerts"
TOPIC_DISPLAY_NAME="AWS Auto-Remediation"
BUCKET_NAME="auto-remediation-logs-${ACCOUNT_ID}-${REGION}"

EMAIL_SV1="${EMAIL_SV1:-24110021@student.hcmute.edu.vn}"
EMAIL_SV2="${EMAIL_SV2:-24110327@student.hcmute.edu.vn}"

echo "======================================================================"
echo "  SETUP SNS & S3 - AWS AUTO INCIDENT REMEDIATION"
echo "  Time (UTC) : $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
echo "  Account ID : ${ACCOUNT_ID}"
echo "  Region     : ${REGION}"
echo "  Tags       : Project=${PROJECT_TAG}, Owner=${OWNER_TAG}"
echo "======================================================================"

# ------------------------------------------------------------------------------
# 2. Tao SNS Standard Topic (remediation-alerts) & gan Tag
#    Luu y: Dung Standard Topic vi FIFO Topic khong ho tro giao thuc Email.
# ------------------------------------------------------------------------------
echo ""
echo "[1/5] Tao hoac lay SNS Standard Topic: ${TOPIC_NAME}..."
TOPIC_ARN="$(aws sns create-topic \
  --name "$TOPIC_NAME" \
  --region "$REGION" \
  --query 'TopicArn' \
  --output text)"

aws sns set-topic-attributes \
  --topic-arn "$TOPIC_ARN" \
  --attribute-name DisplayName \
  --attribute-value "$TOPIC_DISPLAY_NAME" \
  --region "$REGION"

aws sns tag-resource \
  --resource-arn "$TOPIC_ARN" \
  --tags "Key=Project,Value=${PROJECT_TAG}" "Key=Owner,Value=${OWNER_TAG}" \
  --region "$REGION"

echo "      -> TopicArn: ${TOPIC_ARN}"

# ------------------------------------------------------------------------------
# 3. Dang ky (Subscribe) 2 email SV1 va SV2 vao SNS Topic
# ------------------------------------------------------------------------------
echo ""
echo "[2/5] Dang ky email nhan canh bao (SV1 & SV2)..."
for email in "$EMAIL_SV1" "$EMAIL_SV2"; do
  EXISTING_SUB="$(aws sns list-subscriptions-by-topic \
    --topic-arn "$TOPIC_ARN" \
    --region "$REGION" \
    --query "Subscriptions[?Protocol=='email' && Endpoint=='${email}'].SubscriptionArn" \
    --output text)"

  if [[ -n "$EXISTING_SUB" && "$EXISTING_SUB" != "None" ]]; then
    echo "      -> Da ton tai subscription cho ${email} (${EXISTING_SUB})"
  else
    aws sns subscribe \
      --topic-arn "$TOPIC_ARN" \
      --protocol email \
      --notification-endpoint "$email" \
      --region "$REGION" >/dev/null
    echo "      -> Da gui yeu cau subscribe toi ${email} (cho Confirm trong hop thu)"
  fi
done

# ------------------------------------------------------------------------------
# 4. Tao S3 Bucket luu SSM Execution Output Logs
#    Luu y: O us-east-1 KHONG truyen LocationConstraint (quy dinh cua S3 API).
# ------------------------------------------------------------------------------
echo ""
echo "[3/5] Tao S3 Bucket: ${BUCKET_NAME}..."
if aws s3api head-bucket --bucket "$BUCKET_NAME" 2>/dev/null; then
  echo "      -> S3 Bucket da ton tai: ${BUCKET_NAME}"
else
  if [[ "$REGION" == "us-east-1" ]]; then
    aws s3api create-bucket \
      --bucket "$BUCKET_NAME" \
      --region "$REGION" >/dev/null
  else
    aws s3api create-bucket \
      --bucket "$BUCKET_NAME" \
      --region "$REGION" \
      --create-bucket-configuration "LocationConstraint=${REGION}" >/dev/null
  fi
  echo "      -> Da tao S3 Bucket: ${BUCKET_NAME}"
fi

# ------------------------------------------------------------------------------
# 5. Bat Block Public Access, ma hoa mac dinh SSE-S3 (AES256) & gan Tag cho S3
# ------------------------------------------------------------------------------
echo ""
echo "[4/5] Cau hinh bao mat S3 (Block all public access + SSE-S3) & gan Tag..."
aws s3api put-public-access-block \
  --bucket "$BUCKET_NAME" \
  --public-access-block-configuration \
    "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"

aws s3api put-bucket-encryption \
  --bucket "$BUCKET_NAME" \
  --server-side-encryption-configuration \
    '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'

aws s3api put-bucket-tagging \
  --bucket "$BUCKET_NAME" \
  --tagging "TagSet=[{Key=Project,Value=${PROJECT_TAG}},{Key=Owner,Value=${OWNER_TAG}}]"

echo "      -> Da bat Block Public Access = ON"
echo "      -> Da bat Server-Side Encryption = SSE-S3 (AES256)"
echo "      -> Da gan Tag: Project=${PROJECT_TAG}, Owner=${OWNER_TAG}"

# ------------------------------------------------------------------------------
# 6. Kiem chung lai cau hinh da tao
# ------------------------------------------------------------------------------
echo ""
echo "[5/5] Kiem chung nhanh tai nguyen & Tag..."
echo "--- SNS Subscriptions ---"
aws sns list-subscriptions-by-topic \
  --topic-arn "$TOPIC_ARN" \
  --region "$REGION" \
  --query "Subscriptions[].{Endpoint:Endpoint,Protocol:Protocol,Status:SubscriptionArn}" \
  --output table

echo "--- S3 Public Access Block ---"
aws s3api get-public-access-block \
  --bucket "$BUCKET_NAME" \
  --output table

echo "--- S3 Default Encryption ---"
aws s3api get-bucket-encryption \
  --bucket "$BUCKET_NAME" \
  --query "ServerSideEncryptionConfiguration.Rules[].ApplyServerSideEncryptionByDefault" \
  --output table

echo "--- Resource Tags (Project=${PROJECT_TAG}) ---"
aws resourcegroupstaggingapi get-resources \
  --region "$REGION" \
  --tag-filters "Key=Project,Values=${PROJECT_TAG}" \
  --output table

echo ""
echo "======================================================================"
echo "  HOAN TAT!"
echo "  SNS Topic ARN : ${TOPIC_ARN}"
echo "  S3 Bucket     : ${BUCKET_NAME}"
echo "  Buoc tiep theo: Ca SV1 (${EMAIL_SV1}) va SV2 (${EMAIL_SV2})"
echo "  mo hop thu (kiem tra ca Spam) va bam 'Confirm subscription'."
echo "======================================================================"
