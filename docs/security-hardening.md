# Báo cáo Kiểm chứng Bảo mật (Security Hardening Report) — Tuần 3

- **Sinh viên thực hiện:** Nguyễn Hữu Huynh – `24110021` (SV1)
- **Tài khoản kiểm chứng:** AWS Learner Lab `381492048733` (`us-east-1`)
- **Stack CloudFormation:** `auto-remediation-core` ([01-compute-security-storage.yaml](../infra/cloudformation/01-compute-security-storage.yaml)) — trạng thái `CREATE_COMPLETE` (`2026-12-23 14:12:10 UTC+0700`)
- **Ngày kiểm chứng:** `23/12/2026`

---

## 1. Bảng tổng hợp 5 lớp bảo mật đã áp dụng & kiểm chứng

| # | Lớp bảo mật | Cấu hình trong IaC (Stack 1) | Cách kiểm chứng thực tế | Kết quả quan sát | Ảnh minh chứng |
| :-: | :--- | :--- | :--- | :--- | :--- |
| **1** | **Network (Security Group Least-Privilege)** | `auto-remediation-web-sg` (`sg-0041b9f751207bcb`): Inbound TCP `80` (`0.0.0.0/0`), Outbound TCP `443` (`0.0.0.0/0`), **không mở SSH `22`** | Đối chiếu template IaC & Output Stack 1 *(khuyến nghị bổ sung ảnh Console `sv1-w3-06a-sg-iam-audit.png` nếu muốn có ảnh trực tiếp Inbound/Outbound rules)* | Đã triển khai từ CFN (`sg-0041b9f751207bcb`); quản trị hoàn toàn qua SSM Session Manager | [sv1-w3-01-cfn-stack1-complete.png](../evidence/week3/sv1-w3-01-cfn-stack1-complete.png) |
| **2** | **Compute (IMDSv2 & No SSH Key)** | `MetadataOptions`: `HttpEndpoint: enabled`, `HttpTokens: required`, `HttpPutResponseHopLimit: 1`; không gắn `KeyName` (`.pem`); dùng `LabInstanceProfile` | Qua SSM Session Manager trên `i-0ed5503d4f89fa746`: gọi IMDSv1 (`curl -i http://169.254.169.254/latest/meta-data/`) và IMDSv2 (`PUT /latest/api/token` TTL `21600` + `GET .../instance-id`) | **Đạt** — EC2 hiện `IMDSv2: Required`, `IAM role: LabRole`. IMDSv1 trả **`HTTP/1.1 401 Unauthorized`**; IMDSv2 trả **`HTTP/1.1 200 OK`** với body `i-0ed5503d4f89fa746` (`2026-12-23 07:55:19 UTC`) | [sv1-w3-04a-ebs-encrypted.png](../evidence/week3/sv1-w3-04a-ebs-encrypted.png), [sv1-w3-04b-imdsv2-check.png](../evidence/week3/sv1-w3-04b-imdsv2-check.png) |
| **3** | **Storage (EBS Encryption)** | `BlockDeviceMappings`: `/dev/xvda`, `VolumeSize: 8`, `VolumeType: gp3`, `Encrypted: true`, `DeleteOnTermination: true` | EC2 Console → `i-0ed5503d4f89fa746` → tab **Storage** | **Đạt** — Volume `vol-01497d100f4b5dce7` (`8 GiB`, `In-use`/`Attached`), **`Encrypted: Yes`**, KMS key ID `96cc9a1d-276f-44dd-9c2a-8607ecf5fa08` | [sv1-w3-04a-ebs-encrypted.png](../evidence/week3/sv1-w3-04a-ebs-encrypted.png) |
| **4** | **S3 & SNS Security + Lifecycle** | S3 `auto-remediation-logs-381492048733-us-east-1`: BPA 4/4 `true`, SSE-S3 `AES256`, Bucket Policy `EnforceTLSOnly` (`Deny` `s3:*` khi `aws:SecureTransport: "false"`), Lifecycle `DeleteExecutionLogsAfter30Days` (`30` ngày, abort multipart `7` ngày). SNS `remediation-alerts`: `DenyNonHTTPSRequests` + `Allow` cho account root, `cloudwatch.amazonaws.com`, `LabRole` | S3 Console (tabs **Permissions**, **Management**) + truy cập trực tiếp `http://auto-remediation-logs-381492048733-us-east-1.s3.amazonaws.com/` trên trình duyệt | **Đạt** — **Block all public access: `On`**, Bucket policy chứa `EnforceTLSOnly` (`Deny` `aws:SecureTransport: "false"`), Lifecycle `DeleteExecutionLogsAfter30Days` = **`Enabled`** (Current version: `Expires`, Incomplete multipart: `Permanently delete`). Truy cập HTTP trả XML **`<Code>AccessDenied</Code>`** (`RequestId: 5MRJPBVAXTA5CJ9Y`) *(lưu ý: `Properties → Default encryption` `SSE-S3` đã khai báo trong IaC, khuyến nghị bổ sung ảnh tab Properties nếu cần minh chứng Console riêng)* | [sv1-w3-05a-s3-permissions-policy.png](../evidence/week3/sv1-w3-05a-s3-permissions-policy.png), [sv1-w3-05b-s3-encryption-lifecycle.png](../evidence/week3/sv1-w3-05b-s3-encryption-lifecycle.png), [sv1-w3-05c-s3-http-denied.png](../evidence/week3/sv1-w3-05c-s3-http-denied.png) |
| **5** | **Config, Tags & Secret Hygiene** | SSM Parameter Store `/auto-remediation/cwagent-config` (`Type: String`, `Tier: Standard`, `Data type: text`); gắn Tag `Project` + `Owner` trên mọi tài nguyên hỗ trợ Tag; không lưu key/credentials trong Git | SSM Console Parameter Store + CloudShell `aws resourcegroupstaggingapi get-resources` + quét repo (`git ls-files` & `git grep`) | **Đạt** — Parameter Store `arn:aws:ssm:us-east-1:381492048733:parameter/auto-remediation/cwagent-config` (`Version 1`, giữ nguyên `${aws:InstanceId}`); Tag Audit xác nhận `Project=aws-auto-incident-remediation`, `Owner=24110021-NguyenHuuHuynh`, `Name=auto-remediation-web-app` (`2026-12-23 08:21:38 UTC`); **0 secret / key lộ trong repo** | [sv1-w3-02-ssm-param-cwagent.png](../evidence/week3/sv1-w3-02-ssm-param-cwagent.png), [sv1-w3-06b-tags-audit.png](../evidence/week3/sv1-w3-06b-tags-audit.png) |

---

## 2. Kết quả chi tiết các lệnh kiểm chứng thực nghiệm

### 2.1. Kiểm chứng IMDSv2 (SSM Session Manager)
- **Thời điểm:** `Wed Dec 23 07:55:19 UTC 2026`
- **Lệnh thực thi:**
  ```bash
  curl -i --connect-timeout 3 http://169.254.169.254/latest/meta-data/ || true
  TOKEN=$(curl -sS -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
  curl -i -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id
  ```
- **Kết quả:**
  - IMDSv1 (không kèm token): `HTTP/1.1 401 Unauthorized` (`Content-Length: 0`, `Server: EC2ws`).
  - IMDSv2 (kèm token hợp lệ TTL `21600`): `HTTP/1.1 200 OK`, trả về `i-0ed5503d4f89fa746`.

### 2.2. Kiểm chứng S3 HTTP bị từ chối
- **URL thử nghiệm:** `http://auto-remediation-logs-381492048733-us-east-1.s3.amazonaws.com/` (giao thức HTTP không mã hóa)
- **Kết quả:** trình duyệt nhận `<Code>AccessDenied</Code>` / `<Message>Access Denied</Message>` (`RequestId: 5MRJPBVAXTA5CJ9Y`).
- **Ghi chú kỹ thuật trung thực:** do bucket đồng thời bật **Block all public access** và gắn policy **`EnforceTLSOnly`** (`Deny` `aws:SecureTransport: "false"`), mọi truy cập HTTP ẩn danh đều bị từ chối bằng `AccessDenied`.

### 2.3. Kiểm tra Resource Tags (thay thế Tag Editor UI)
- **Thời điểm:** `Wed Dec 23 08:21:38 AM UTC 2026`
- **Lệnh thực thi:**
  ```bash
  aws resourcegroupstaggingapi get-resources --region us-east-1 \
    --tag-filters "Key=Project,Values=aws-auto-incident-remediation" \
    --query "ResourceTagMappingList[].{ARN:ResourceARN,Tags:Tags}" --output table
  ```
- **Kết quả:** hiển thị tài nguyên `arn:aws:ec2:us-east-1:381492048733:instance/i-0ed5503d4f89fa746` mang đủ tag `Project=aws-auto-incident-remediation`, `Owner=24110021-NguyenHuuHuynh`, `Name=auto-remediation-web-app` cùng các tag tự động của CloudFormation (`aws:cloudformation:stack-name`, `stack-id`, `logical-id`).

### 2.4. Quét Secret trên Repository local (PowerShell)
- **Ngày chạy:** `23/12/2026`
- **Lệnh 1 (tên file nhạy cảm):**
  ```powershell
  git ls-files | Select-String -Pattern '\.pem$|\.ppk$|\.env$|credentials'
  ```
  → **Kết quả:** không có kết quả khớp (0 file nhạy cảm được commit).
- **Lệnh 2 (mẫu AWS key / private key):**
  ```powershell
  git grep -n -E 'AKIA[0-9A-Z]{16}|ASIA[0-9A-Z]{16}|BEGIN (RSA|OPENSSH|EC) PRIVATE KEY|aws_secret_access_key'
  ```
  → **Kết quả:** không có kết quả khớp (`exit code 1`, 0 secret bị lộ).

---

## 3. Ghi nhận trung thực các giới hạn AWS Learner Lab

1. **Không tạo IAM Role / Instance Profile tùy chỉnh:** Learner Lab chặn `iam:CreateRole` và `iam:CreateInstanceProfile`, nên hệ thống tái sử dụng `LabInstanceProfile` (cho EC2) và `LabRole` (cho EventBridge Target & `AutomationAssumeRole`) thay vì tách role least-privilege riêng cho từng thành phần.
2. **Tag Editor trên Console UI bị chặn:** Learner Lab chặn quyền `resource-explorer:ListResourceTypes` khi mở Tag Editor UI (đã ghi nhận từ Tuần 1), do đó nhóm kiểm chứng tag qua CLI `aws resourcegroupstaggingapi get-resources`.
3. **CloudTrail → CloudWatch Logs bị cấm:** theo quy định AWS Learner Lab, nhóm không bật Trail đẩy sang CloudWatch Logs mà đối chiếu audit qua **CloudTrail Event History** mặc định.
4. **SSM Parameter Store `SecureString` vs `String`:** `/auto-remediation/cwagent-config` chỉ chứa JSON cấu hình dịch vụ (không có mật khẩu hay API key) nên được lưu với kiểu **`String`**. Nhóm chưa thực nghiệm tạo `SecureString` với KMS key mặc định `alias/aws/ssm` trong phiên này.
5. **KMS Custom Key (CMK):** sử dụng mã hóa mặc định do AWS quản lý (`SSE-S3 AES256` cho S3 và default KMS key `96cc9a1d-276f-44dd-9c2a-8607ecf5fa08` cho EBS) do giới hạn quyền tạo/quản trị CMK trên Learner Lab.
6. **Chi phí Detailed Monitoring:** `EnableDetailedMonitoring` được đặt mặc định `"false"` trong Stack 1 để bảo vệ ngân sách Lab, chỉ bật `"true"` khi chạy kiểm thử E2E `alarm-high-cpu` (chu kỳ `60s`).

---