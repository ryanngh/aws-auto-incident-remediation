#!/usr/bin/env bash
# Tao 3 CloudWatch Alarms cho do an Auto Incident Remediation (Region: us-east-1)
# Cach chay:
#   ./infra/setup-cloudwatch-alarms.sh <INSTANCE_ID> [OWNER_TAG]
# Vi du:
#   ./infra/setup-cloudwatch-alarms.sh i-0a8e732afe61d4cd8 24110021-NguyenHuuHuynh

set -e

INSTANCE_ID="$1"
OWNER_TAG="${2:-24110327-LeThiHongThao}"

if [ -z "$INSTANCE_ID" ]; then
  echo "Thieu INSTANCE_ID. Cach dung: $0 <INSTANCE_ID> [OWNER_TAG]"
  exit 1
fi

REGION="us-east-1"
PROJECT_TAG="aws-auto-incident-remediation"
ACCOUNT_ID=$(aws sts get-caller-identity --query "Account" --output text)
SNS_TOPIC_ARN="arn:aws:sns:${REGION}:${ACCOUNT_ID}:remediation-alerts"

echo "Account ID : $ACCOUNT_ID"
echo "Instance ID: $INSTANCE_ID"
echo "SNS Topic  : $SNS_TOPIC_ARN"
echo "Tags       : Project=$PROJECT_TAG, Owner=$OWNER_TAG"

# 1. Alarm Dead Service: nginx dung (procstat_lookup_pid_count < 1 trong 1 phut)
aws cloudwatch put-metric-alarm \
  --region "$REGION" \
  --alarm-name "alarm-nginx-down" \
  --alarm-description "Phat hien nginx dung tren $INSTANCE_ID" \
  --namespace "CWAgent" \
  --metric-name "procstat_lookup_pid_count" \
  --dimensions "Name=InstanceId,Value=${INSTANCE_ID}" \
  --statistic "Minimum" \
  --period 60 \
  --evaluation-periods 1 \
  --threshold 1 \
  --comparison-operator "LessThanThreshold" \
  --treat-missing-data "breaching" \
  --alarm-actions "$SNS_TOPIC_ARN" \
  --tags "Key=Project,Value=${PROJECT_TAG}" "Key=Owner,Value=${OWNER_TAG}"

# 2. Alarm Full Disk: dung luong o / > 80% trong 1 phut
aws cloudwatch put-metric-alarm \
  --region "$REGION" \
  --alarm-name "alarm-high-disk" \
  --alarm-description "Phat hien o dia > 80% tren $INSTANCE_ID" \
  --namespace "CWAgent" \
  --metric-name "disk_used_percent" \
  --dimensions "Name=InstanceId,Value=${INSTANCE_ID}" \
  --statistic "Average" \
  --period 60 \
  --evaluation-periods 1 \
  --threshold 80 \
  --comparison-operator "GreaterThanThreshold" \
  --treat-missing-data "notBreaching" \
  --alarm-actions "$SNS_TOPIC_ARN" \
  --tags "Key=Project,Value=${PROJECT_TAG}" "Key=Owner,Value=${OWNER_TAG}"

# 3. Alarm High CPU: CPU > 80% lien tuc 2 phut (tranh reboot nham khi tang dot bien)
aws cloudwatch put-metric-alarm \
  --region "$REGION" \
  --alarm-name "alarm-high-cpu" \
  --alarm-description "Phat hien CPU > 80% lien tuc 2 phut tren $INSTANCE_ID" \
  --namespace "AWS/EC2" \
  --metric-name "CPUUtilization" \
  --dimensions "Name=InstanceId,Value=${INSTANCE_ID}" \
  --statistic "Average" \
  --period 60 \
  --evaluation-periods 2 \
  --threshold 80 \
  --comparison-operator "GreaterThanThreshold" \
  --treat-missing-data "notBreaching" \
  --alarm-actions "$SNS_TOPIC_ARN" \
  --tags "Key=Project,Value=${PROJECT_TAG}" "Key=Owner,Value=${OWNER_TAG}"

echo "Da tao xong 3 CloudWatch Alarms:"
aws cloudwatch describe-alarms \
  --region "$REGION" \
  --alarm-names alarm-nginx-down alarm-high-disk alarm-high-cpu \
  --query "MetricAlarms[].{Name:AlarmName,Metric:MetricName,Threshold:Threshold,State:StateValue}" \
  --output table \
  --no-cli-pager
