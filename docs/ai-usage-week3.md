# Nhật ký sử dụng AI (AI Usage Declaration) - Tuần 3

- **Đề tài:** Automated Incident Remediation with CloudWatch Alarm & SSM Automation
- **Sinh viên thực hiện:**
  - **SV1:** Nguyễn Hữu Huynh (`24110021`)
  - **SV2:** Lê Thị Hồng Thảo (`24110327`)

---

## Phần 1: Sinh viên 1 - Nguyễn Hữu Huynh (`24110021`)

*(SV1 tự điền)*

---

## Phần 2: Sinh viên 2 - Lê Thị Hồng Thảo (`24110327`)

### 2.1. Tra cứu cú pháp CloudFormation cho `MetricFilter` & `DashboardBody` (`infra/cloudformation/02-monitoring-automation.yaml`)

**AI TOOL:** Google Gemini

**PROMPT**

> Cho ví dụ ngắn cú pháp khai báo `AWS::Logs::MetricFilter` lọc mã lỗi HTTP `5xx` từ log truy cập `nginx`, và cách viết JSON `DashboardBody` trong `AWS::CloudWatch::Dashboard` kết hợp `!Sub` và `Fn::ImportValue` để tham chiếu `InstanceId`, `LogGroupName` từ Stack 1.

**AI TẠO RA**

- Gợi ý mẫu `FilterPattern` theo định dạng `nginx` combined log (`status_code=5*`) đẩy về custom metric `AutoRemediation/Nginx` / `Nginx5xxCount` với `DefaultValue: 0`.
- Gợi ý cách dùng `!Sub` dạng danh sách 2 phần tử trong `DashboardBody` để truyền biến cục bộ `TargetInstanceId` và `TargetLogGroupName` mà không xung đột cú pháp YAML khi lồng `Fn::ImportValue`.

```yaml
Nginx5xxMetricFilter:
  Type: AWS::Logs::MetricFilter
  Properties:
    FilterName: nginx-5xx-count
    LogGroupName: !If [HasLogGroupName, !Ref LogGroupName, Fn::ImportValue: !Sub "${CoreStackName}-LogGroupName"]
    FilterPattern: '[ip, dash, user, date, tz, request, status_code=5*, bytes, ...]'
    MetricTransformations:
      - MetricNamespace: AutoRemediation/Nginx
        MetricName: Nginx5xxCount
        MetricValue: "1"
        DefaultValue: 0
```

**SV ĐÃ SỬA/KIỂM CHỨNG**

- Tự ghép toàn bộ 3 SSM Automation Runbooks (`restart-service`, `clean-disk`, `reboot-ec2`), 3 CloudWatch Alarms và 3 EventBridge Rules đã hoàn thiện ở Tuần 2 vào [infra/cloudformation/02-monitoring-automation.yaml](../infra/cloudformation/02-monitoring-automation.yaml), tự thiết kế bố cục 7 widgets cho `AutoRemediation-Dashboard`.
- Phối hợp cùng Hữu Huynh đồng bộ tên Cross-Stack Export theo `${CoreStackName}-*` (`commit 0b6c62d`), tự chạy `aws cloudformation validate-template` cho cả Stack 1 và Stack 2 trên **AWS CloudShell (Lab `452263576120`, `us-east-1`)** xác nhận không lỗi cú pháp (`evidence/week3/sv2-w3-01-cfn-validate-templates.png`, commit `89bfa23`, `4e933a4`).

---

### 2.2. Tham khảo xử lý lấy Default VPC & làm rỗng S3 trước khi xóa Stack (`infra/deploy.sh`, `infra/cleanup.sh`)

**AI TOOL:** Google Gemini

**PROMPT**

> Trong AWS CLI bash script, làm sao tự lấy Default VPC ID truyền vào `aws cloudformation deploy` và làm rỗng S3 bucket trước khi chạy `aws cloudformation delete-stack` theo thứ tự Stack 2 → Stack 1 để tránh lỗi `DELETE_FAILED`?

**AI TẠO RA**

- Gợi ý truy vấn Default VPC bằng `aws ec2 describe-vpcs --filters Name=is-default,Values=true` để tự động điền tham số bắt buộc `VpcId` của Stack 1.
- Gợi ý đọc `OutputS3BucketName` từ Outputs của Stack 1, chạy `aws s3 rm --recursive` trước rồi mới gọi `delete-stack` kèm `aws cloudformation wait stack-delete-complete` cho Stack 2 trước khi xóa Stack 1.

```bash
VPC_ID="$(aws ec2 describe-vpcs --region "$REGION" \
  --filters Name=is-default,Values=true \
  --query 'Vpcs[0].VpcId' --output text)"

aws s3 rm "s3://${BUCKET_NAME}" --recursive --region "$REGION" || true
aws cloudformation delete-stack --region "$REGION" --stack-name auto-remediation-monitoring
aws cloudformation wait stack-delete-complete --region "$REGION" --stack-name auto-remediation-monitoring
```

**SV ĐÃ SỬA/KIỂM CHỨNG**

- Tự hoàn thiện [infra/deploy.sh](../infra/deploy.sh) và [infra/cleanup.sh](../infra/cleanup.sh) theo chuẩn script của nhóm (kiểm tra cứng Region `us-east-1`/`us-west-2`, tự gán `OwnerTag` theo Account ID, tắt `AWS_PAGER` và in bảng Outputs/xác nhận `DELETE_COMPLETE`).
- Tự chạy thực tế `./infra/deploy.sh` trên **AWS CloudShell (Lab `452263576120`)** dựng mới thành công 100% cả 2 Stack (`i-0b61ae0254edbf281`), xác nhận `AutoRemediation-Dashboard` & 3 Alarms lên đầy đủ (`sv2-w3-02`, `sv2-w3-03`).
- Tự chạy kiểm thử edge-case `reboot-ec2` sai `InstanceId` (`i-0000000000000000`) xác nhận `RebootEC2Instance` báo `Failed`, `NotifyFailure` chạy `Success` (execution `b10e8609-...`) và nhận đúng email `[Auto-Remediation][FAILED]` (`sv2-w3-04`, `sv2-w3-04b`).
- Tự chạy `./infra/cleanup.sh` xác nhận làm rỗng S3 thành công và cả 2 Stack đạt `DELETE_COMPLETE` với chi phí duy trì `$0` (`sv2-w3-05`, commit `5ca7f52`), sau đó tự tổng hợp số liệu từ ảnh chụp thực tế vào `docs/week3-test-results.md` và worklog Tuần 3.

---
