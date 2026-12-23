#!/usr/bin/env bash
# ==============================================================================
# Script: infra/cleanup.sh
# Muc dich: Lam rong S3 log bucket va xoa sach ca 2 CloudFormation Stacks theo
#           dung thu tu phu thuoc (Stack 2 -> Stack 1) de bao ve ngan sach Lab
# Tac gia:  Le Thi Hong Thao - 24110327 (SV2)
# Region:   us-east-1 (tuan thu AWS Learner Lab: chi dung us-east-1 / us-west-2)
#
# Cach chay (tren AWS CloudShell hoac may da cau hinh AWS CLI):
#   chmod +x infra/cleanup.sh
#   ./infra/cleanup.sh
# ==============================================================================

set -euo pipefail

# Tat pager cua AWS CLI v2 de script khong bi dung cho nhan 'q'
export AWS_PAGER=""

# ------------------------------------------------------------------------------
# 1. Kiem tra Region & AWS Account ID
# ------------------------------------------------------------------------------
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

echo "======================================================================"
echo "  CLEANUP INFRASTRUCTURE (IaC) - AWS AUTO INCIDENT REMEDIATION"
echo "  Time (UTC) : $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
echo "  Account ID : ${ACCOUNT_ID}"
echo "  Region     : ${REGION}"
echo "======================================================================"

stack_exists() {
  local stack_name="$1"
  aws cloudformation describe-stacks \
    --region "$REGION" \
    --stack-name "$stack_name" >/dev/null 2>&1
}

# ------------------------------------------------------------------------------
# 2. Doc ten S3 Output Bucket tu Stack 1 Outputs va lam rong truoc khi xoa Stack
#    (Bat buoc: CloudFormation se DELETE_FAILED neu S3 bucket con du lieu)
# ------------------------------------------------------------------------------
echo ""
echo "[1/4] Kiem tra va lam rong S3 Output Bucket..."
BUCKET_NAME=""
if stack_exists "$STACK1_NAME"; then
  BUCKET_NAME="$(aws cloudformation describe-stacks \
    --region "$REGION" \
    --stack-name "$STACK1_NAME" \
    --query "Stacks[0].Outputs[?OutputKey=='OutputS3BucketName'].OutputValue" \
    --output text 2>/dev/null || true)"
fi

if [[ -z "$BUCKET_NAME" || "$BUCKET_NAME" == "None" ]]; then
  BUCKET_NAME="auto-remediation-logs-${ACCOUNT_ID}-${REGION}"
fi

if aws s3api head-bucket --bucket "$BUCKET_NAME" 2>/dev/null; then
  echo "      -> Dang lam rong s3://${BUCKET_NAME}..."
  aws s3 rm "s3://${BUCKET_NAME}" --recursive --region "$REGION" || true
  echo "      -> Da lam rong S3 bucket: ${BUCKET_NAME}"
else
  echo "      -> Khong tim thay S3 bucket '${BUCKET_NAME}' (bo qua)."
fi

# ------------------------------------------------------------------------------
# 3. Xoa Stack 2 (auto-remediation-monitoring) truoc vi dang Import tu Stack 1
# ------------------------------------------------------------------------------
echo ""
echo "[2/4] Xoa Stack 2: ${STACK2_NAME}..."
if stack_exists "$STACK2_NAME"; then
  aws cloudformation delete-stack \
    --region "$REGION" \
    --stack-name "$STACK2_NAME"
  echo "      -> Dang cho ${STACK2_NAME} dat DELETE_COMPLETE..."
  aws cloudformation wait stack-delete-complete \
    --region "$REGION" \
    --stack-name "$STACK2_NAME"
  echo "      -> DA XOA SACH Stack 2: ${STACK2_NAME} (DELETE_COMPLETE)"
else
  echo "      -> Stack 2 '${STACK2_NAME}' khong ton tai (bo qua)."
fi

# ------------------------------------------------------------------------------
# 4. Xoa Stack 1 (auto-remediation-core)
# ------------------------------------------------------------------------------
echo ""
echo "[3/4] Xoa Stack 1: ${STACK1_NAME}..."
if stack_exists "$STACK1_NAME"; then
  aws cloudformation delete-stack \
    --region "$REGION" \
    --stack-name "$STACK1_NAME"
  echo "      -> Dang cho ${STACK1_NAME} dat DELETE_COMPLETE..."
  aws cloudformation wait stack-delete-complete \
    --region "$REGION" \
    --stack-name "$STACK1_NAME"
  echo "      -> DA XOA SACH Stack 1: ${STACK1_NAME} (DELETE_COMPLETE)"
else
  echo "      -> Stack 1 '${STACK1_NAME}' khong ton tai (bo qua)."
fi

# ------------------------------------------------------------------------------
# 5. Xac nhan lai trang thai Stacks & EC2 con lai tren Region
# ------------------------------------------------------------------------------
echo ""
echo "[4/4] Xac nhan trang thai cleanup:"
echo "--- Active CloudFormation Stacks ---"
aws cloudformation list-stacks \
  --region "$REGION" \
  --stack-status-filter CREATE_COMPLETE UPDATE_COMPLETE ROLLBACK_COMPLETE DELETE_IN_PROGRESS DELETE_FAILED \
  --query "StackSummaries[?StackName=='${STACK1_NAME}' || StackName=='${STACK2_NAME}'].{StackName:StackName,Status:StackStatus}" \
  --output table

echo "--- Recently Deleted Stacks (DELETE_COMPLETE) ---"
aws cloudformation list-stacks \
  --region "$REGION" \
  --stack-status-filter DELETE_COMPLETE \
  --query "StackSummaries[?StackName=='${STACK1_NAME}' || StackName=='${STACK2_NAME}'].{StackName:StackName,Status:StackStatus,DeletedTime:DeletionTime}" \
  --output table

echo ""
echo "======================================================================"
echo "  CLEANUP HOAN TAT! (DELETE_COMPLETE - Chi phi duy tri: \$0)"
echo "======================================================================"
