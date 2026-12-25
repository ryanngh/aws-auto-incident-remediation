# Nhật ký sử dụng AI (AI Usage Declaration) - Tuần 3

- **Đề tài:** Automated Incident Remediation with CloudWatch Alarm & SSM Automation
- **Sinh viên thực hiện:**
  - **SV1:** Nguyễn Hữu Huynh (`24110021`)
  - **SV2:** Lê Thị Hồng Thảo (`24110327`)

---

## Phần 1: Sinh viên 1 - Nguyễn Hữu Huynh (`24110021`)

### 1.1. Thiết kế & sửa lỗi CloudFormation Stack 1 (`infra/cloudformation/01-compute-security-storage.yaml`)

**AI TOOL:** Google Gemini Helium (Medium)

**PROMPT**

> Đọc kế hoạch Tuần 3 và viết độc lập template `infra/cloudformation/01-compute-security-storage.yaml` gồm: Security Group least-privilege (In `80`, Out `443`, không SSH `22`), SSM Parameter Store `/auto-remediation/cwagent-config`, EC2 AL2023 ép IMDSv2 + EBS `8 GiB gp3` Encrypted + `UserData` tự cài `nginx` & CloudWatch Agent, S3 Bucket (BPA, SSE-S3, Policy ép HTTPS, Lifecycle `30` ngày), CloudWatch Log Group (`7` ngày), SNS Standard Topic + Policy ép HTTPS (cho phép `cloudwatch.amazonaws.com` & `LabRole`), và 4 Cross-Stack Exports. Sau đó sửa lỗi deploy `"SecurityGroupEgress cannot be specified without VpcId"`.

**AI TẠO RA**

- Khung template YAML CloudFormation (`AWSTemplateFormatVersion: "2010-09-09"`) tuân thủ AWS Learner Lab (không khai báo `AWS::IAM::Role` / `AWS::IAM::InstanceProfile`, tái sử dụng `LabInstanceProfile` & `LabRole`).
- Thiết lập bảo mật chính: `MetadataOptions` (`HttpTokens: required`, `HttpPutResponseHopLimit: 1`), `BlockDeviceMappings` (`gp3`, `8 GiB`, `Encrypted: true`, `DeleteOnTermination: true`), dùng `${!aws:InstanceId}` trong `!Sub` của `CwAgentConfigParameter` để giữ nguyên biến cho CloudWatch Agent, vòng lặp retry 3 lần trong `UserData` khi kéo config từ SSM Parameter Store, và bổ sung tham số `VpcId` (`AWS::EC2::VPC::Id`) gắn vào `WebAppSecurityGroup`.

```yaml
VpcId:
  Type: AWS::EC2::VPC::Id
  Description: VPC ID where the Security Group and EC2 instance will be deployed.

MetadataOptions:
  HttpEndpoint: enabled
  HttpTokens: required
  HttpPutResponseHopLimit: 1
BlockDeviceMappings:
  - DeviceName: /dev/xvda
    Ebs:
      VolumeSize: 8
      VolumeType: gp3
      Encrypted: true
      DeleteOnTermination: true
```

**SV ĐÃ SỬA/KIỂM CHỨNG**

- Rà soát lại template và yêu cầu tinh gọn comment chỉ giữ các khối tiêu đề tài nguyên (1, 2, 3, 4, 4b, 5, 5b, 6); kiểm tra cảnh báo đỏ trên VS Code là báo giả do extension YAML mặc định chưa biết intrinsic tags (`!Ref`, `!Sub`, `!Equals`).
- Dọn sạch tài nguyên thủ công Tuần 2 trên Lab `381492048733` (`us-east-1`), xóa file cũ trên CloudShell (`rm -f`) khi upload bản sửa `VpcId`, xóa stack `ROLLBACK_COMPLETE`, chạy `aws cloudformation validate-template` và deploy lại bằng Default VPC ID xác nhận `CREATE_COMPLETE` (`i-0ed5503d4f89fa746`, `commit b2e683e`).
- Tự kiểm chứng thực tế trên AWS Console & SSM Session Manager đủ 5 lớp bảo mật (IMDSv1 `401` / IMDSv2 `200`, EBS `Encrypted: Yes`, S3 BPA `On` + `EnforceTLSOnly` + Lifecycle `30` ngày + HTTP trả `<Code>AccessDenied</Code>`, Tag Audit qua CLI, `git grep` secret scan = 0) và lưu tại [security-hardening.md](security-hardening.md) (`sv1-w3-01` đến `sv1-w3-06b`, commit `16c0b2c`).

---

### 1.2. Viết script test edge-case lỗi cấu hình `nginx` (`test-scripts/simulate-nginx-config-error.sh`) & đối chiếu nhánh `onFailure`

**AI TOOL:** Google Gemini Helium (Medium)

**PROMPT**

> Viết script bash `test-scripts/simulate-nginx-config-error.sh` có 2 chế độ `apply` và `restore`: tạo file cấu hình lỗi cú pháp `/etc/nginx/conf.d/bad-test.conf` rồi dừng `nginx` để kiểm chứng nhánh `onFailure` (`NotifyFailure`) của runbook `restart-service`, và gỡ file lỗi khi kiểm thử xong.

**AI TẠO RA**

- Script bash (`set -euo pipefail`, UTF-8 không BOM, xuống dòng LF) tách 2 chế độ:
  - `apply`: ghi chỉ thị sai cú pháp vào `/etc/nginx/conf.d/bad-test.conf`, chạy `sudo nginx -t || true` và `sudo systemctl stop nginx`.
  - `restore`: xóa file `/etc/nginx/conf.d/bad-test.conf` và chạy `sudo nginx -t` xác nhận cú pháp hợp lệ.

```bash
case "$ACTION" in
  apply)
    sudo tee "$BAD_CONF" >/dev/null <<'EOF'
this_is_not_a_valid_nginx_directive;
EOF
    sudo nginx -t || true
    sudo systemctl stop nginx
    ;;
  restore)
    sudo rm -f "$BAD_CONF"
    sudo nginx -t
    ;;
esac
```

**SV ĐÃ SỬA/KIỂM CHỨNG**

- Kiểm tra cú pháp bằng `bash -n`, triển khai Stack 2 (`auto-remediation-monitoring`) trên Lab `381492048733` (sau khi đồng bộ Export `${CoreStackName}-*` ở `commit 0b6c62d`), và chụp trực tiếp `AutoRemediation-Dashboard` live khi `nginx` dừng (`sv1-w3-07`, `sv1-w3-08`).
- Chạy thực tế trong SSM Session Manager trên `i-0ed5503d4f89fa746` (`23/12/2026 08:53:31 UTC`), xác nhận `nginx -t` báo `unknown directive "this_is_not_a_valid_nginx_directive"`; kiểm tra chi tiết `Executed steps` của SSM Automation (lưu ý trạng thái tổng vẫn hiện `Success` khi `NotifyFailure` chạy xong nhờ `isEnd: true`), đối chiếu email `[FAILED]` và log `stderr` trên S3 (`sv1-w3-09`).
- Gỡ file lỗi (`nginx: configuration file /etc/nginx/nginx.conf test is successful`), chạy lại `restart-service` xác nhận tự hồi phục, test `clean-disk` idempotent khi ổ đĩa đang sạch (`~23.3%`), đối chiếu CloudTrail Event History (`SendCommand` lúc `15:46`, `15:56`, `16:24`, `16:25`) và tạm tắt alarm action + Stop EC2 cuối buổi (`sv1-w3-10`, commit `cbd2819`).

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
    LogGroupName:
      !If [
        HasLogGroupName,
        !Ref LogGroupName,
        Fn::ImportValue: !Sub "${CoreStackName}-LogGroupName",
      ]
    FilterPattern: "[ip, dash, user, date, tz, request, status_code=5*, bytes, ...]"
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
