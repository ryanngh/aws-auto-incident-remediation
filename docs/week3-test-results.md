# Kết quả kiểm thử Tuần 3 (Week 3 Test Results)

- **Người tổng hợp:** Lê Thị Hồng Thảo – `24110327` (SV2)
- **Ngày kiểm thử:** `23/12/2026`
- **Tài khoản tích hợp E2E & Security Hardening (SV1):** `381492048733` (Nguyễn Hữu Huynh – `24110021`, Region `us-east-1`, EC2 `i-0ed5503d4f89fa746`)
- **Tài khoản kiểm chứng tái dựng sạch IaC (SV2):** `452263576120` (Lê Thị Hồng Thảo – `24110327`, Region `us-east-1`, EC2 `i-0b61ae0254edbf281`)

---

## 1. Kết quả kiểm chứng tái dựng hạ tầng bằng IaC trên cả 2 tài khoản AWS

Cả 2 CloudFormation Stacks (`01-compute-security-storage.yaml` và `02-monitoring-automation.yaml`) đã vượt qua `aws cloudformation validate-template` và được triển khai độc lập trên cả 2 tài khoản AWS Academy Learner Lab (`us-east-1`):

| Hạng mục kiểm chứng | Lab SV1 (`381492048733` – Hữu Huynh) | Lab SV2 (`452263576120` – Hồng Thảo, tài khoản sạch) | Minh chứng |
| :--- | :--- | :--- | :--- |
| **Validate Templates** | Hợp lệ cả Stack 1 & Stack 2 | PASS cả `01-compute-security-storage.yaml` & `02-monitoring-automation.yaml` trên CloudShell (`07:51 UTC`) | [sv2-w3-01-cfn-validate-templates.png](../evidence/week3/sv2-w3-01-cfn-validate-templates.png) |
| **Triển khai Stack 1 (`auto-remediation-core`)** | `CREATE_COMPLETE` (`14:12:10 UTC+7`), EC2 `i-0ed5503d4f89fa746`, SG `sg-0041b9f751207bcb`, S3 `auto-remediation-logs-381492048733-us-east-1`, SSM Param `/auto-remediation/cwagent-config` | Chạy 1 lệnh `./infra/deploy.sh` (`08:23:29 UTC`), tự lấy Default VPC `vpc-0fb8ddbbde7c5cc9` → `CREATE_COMPLETE`, EC2 `i-0b61ae0254edbf281`, Web `http://13.223.84.210` | [sv1-w3-01-cfn-stack1-complete.png](../evidence/week3/sv1-w3-01-cfn-stack1-complete.png), [sv1-w3-02-ssm-param-cwagent.png](../evidence/week3/sv1-w3-02-ssm-param-cwagent.png), [sv1-w3-03-ec2-userdata-cwagent.png](../evidence/week3/sv1-w3-03-ec2-userdata-cwagent.png), [sv2-w3-02-clean-deploy-stacks.png](../evidence/week3/sv2-w3-02-clean-deploy-stacks.png) |
| **Triển khai Stack 2 (`auto-remediation-monitoring`)** | `CREATE_COMPLETE` (`15:35:09 UTC+7`), tạo đủ **11 resources** (3 SSM Docs, 3 Alarms, 3 EventBridge Rules, Metric Filter, Dashboard) qua `Fn::ImportValue` | `CREATE_COMPLETE` tự động ngay sau Stack 1 trong cùng lần chạy `./infra/deploy.sh`, sinh URL `AutoRemediation-Dashboard` | [sv1-w3-07-cfn-stack2-complete.png](../evidence/week3/sv1-w3-07-cfn-stack2-complete.png), [sv2-w3-02-clean-deploy-stacks.png](../evidence/week3/sv2-w3-02-clean-deploy-stacks.png) |
| **EC2 `UserData` tự cấu hình** | Tự cài `nginx` + `amazon-cloudwatch-agent`, kéo config từ Parameter Store `/auto-remediation/cwagent-config`, đẩy metric `CWAgent` không cần SSH | Tự cài `nginx` + CWAgent; metric `procstat_lookup_pid_count = 3` và `disk_used_percent = 23.2%` tự lên Dashboard | [sv1-w3-03-ec2-userdata-cwagent.png](../evidence/week3/sv1-w3-03-ec2-userdata-cwagent.png), [sv2-w3-03-sv2-dashboard-alarms.png](../evidence/week3/sv2-w3-03-sv2-dashboard-alarms.png) |
| **Cleanup (`./infra/cleanup.sh`)** | Kiểm tra audit CloudTrail & dừng/dọn tài nguyên sau buổi test | Chạy `./infra/cleanup.sh` (`08:54:07 UTC`): tự làm rỗng S3 (xóa `ssm-logs/restart-service/.../stdout`), xóa Stack 2 (`08:54:13 UTC`) → xóa Stack 1 (`08:55:46 UTC`), cả 2 đạt **`DELETE_COMPLETE`** (chi phí duy trì `$0`) | [sv1-w3-10-e2e-cloudtrail-cleanup.png](../evidence/week3/sv1-w3-10-e2e-cloudtrail-cleanup.png), [sv2-w3-05-cleanup-delete-complete.png](../evidence/week3/sv2-w3-05-cleanup-delete-complete.png) |

---

## 2. Kết quả kiểm chứng CloudWatch Dashboard & Metric Filter

| Thành phần giám sát | Cấu hình IaC (`02-monitoring-automation.yaml`) | Quan sát thực tế trên AWS Console | Minh chứng |
| :--- | :--- | :--- | :--- |
| **Alarm Status Widget** | Theo dõi 3 Alarm: `alarm-nginx-down`, `alarm-high-disk`, `alarm-high-cpu` | Trên Lab SV2 (`15:34 UTC+7`): cả 3 Alarm xanh **`OK`**. Trên Lab SV1 (`15:47 UTC+7`): khi giả lập dừng `nginx`, `alarm-nginx-down` lập tức chuyển đỏ **`ALARM`**, 2 Alarm còn lại giữ xanh `OK` | [sv2-w3-03-sv2-dashboard-alarms.png](../evidence/week3/sv2-w3-03-sv2-dashboard-alarms.png), [sv1-w3-08-cw-dashboard-live.png](../evidence/week3/sv1-w3-08-cw-dashboard-live.png) |
| **CPU, Disk & Nginx PID Widgets** | `AWS/EC2 CPUUtilization` (ngưỡng `80%`), `CWAgent disk_used_percent` (ngưỡng `80%`), `CWAgent procstat_lookup_pid_count` (ngưỡng `< 1`) | Trên Lab SV1: hiển thị trực tiếp đường `procstat_lookup_pid_count` tụt từ `3` xuống `0` vượt đường đỏ `< 1` lúc `~08:44 UTC`, `CPUUtilization ~ 0.77%`, `disk_used_percent ~ 23.3%`. Trên Lab SV2: CPU, Disk (`23.2%`) và Nginx PID (`3`) lên đều sau khi deploy | [sv1-w3-08-cw-dashboard-live.png](../evidence/week3/sv1-w3-08-cw-dashboard-live.png), [sv2-w3-03-sv2-dashboard-alarms.png](../evidence/week3/sv2-w3-03-sv2-dashboard-alarms.png) |
| **EventBridge Invocations Widget** | `AWS/Events` `Invocations` & `FailedInvocations` cho 3 Rule (`rule-alarm-nginx-down`, `rule-alarm-high-disk`, `rule-alarm-high-cpu`) | Trên Lab SV2: ghi nhận `Invocations = 1` (khớp lượt tự động `restart-service` `dfd8e107-...` lúc `08:26:11 UTC`), `FailedInvocations = 0` | [sv2-w3-03-sv2-dashboard-alarms.png](../evidence/week3/sv2-w3-03-sv2-dashboard-alarms.png) |
| **Metric Filter `nginx-5xx-count`** | Lọc HTTP `5xx` từ Log Group `/aws/ec2/auto-remediation/nginx` → `AutoRemediation/Nginx` / `Nginx5xxCount` (`DefaultValue: 0`) | Stack 2 tạo `Nginx5xxMetricFilter` (`CREATE_COMPLETE`); widget `Nginx HTTP 5xx Count (Metric Filter)` trên Dashboard SV1 hiển thị điểm dữ liệu `0` tại `08:37–08:45 UTC` xác nhận pipeline lọc log hoạt động | [sv1-w3-07-cfn-stack2-complete.png](../evidence/week3/sv1-w3-07-cfn-stack2-complete.png), [sv1-w3-08-cw-dashboard-live.png](../evidence/week3/sv1-w3-08-cw-dashboard-live.png) |

---

## 3. Kết quả kiểm thử Tích hợp IaC E2E & Edge-case / Failure Path

| Kịch bản kiểm thử | Tài khoản AWS | Execution ID & Người gọi | Thời gian (UTC → UTC+7) | Hành vi & Kết quả quan sát | Minh chứng |
| :--- | :---: | :--- | :---: | :--- | :--- |
| **IaC E2E: `restart-service` tự chạy sau deploy** | `452263576120` (SV2) | `dfd8e107-07dc-49c2-a5cf-f65a4dbc293e` (`assumed-role/LabRole`) | `08:26:11 → 08:26:17` (`15:26:11`, **6 s**) | Ngay sau khi dựng hạ tầng bằng `./infra/deploy.sh`, `alarm-nginx-down` tự kích hoạt `restart-service` qua EventBridge + `LabRole`, đạt **`Success`** và lưu `stdout` lên S3 `ssm-logs/restart-service/6b331f68-.../stdout` | [sv2-w3-03-sv2-dashboard-alarms.png](../evidence/week3/sv2-w3-03-sv2-dashboard-alarms.png), [sv2-w3-05-cleanup-delete-complete.png](../evidence/week3/sv2-w3-05-cleanup-delete-complete.png) |
| **IaC E2E: `restart-service` trên hạ tầng CFN** | `381492048733` (SV1) | `b4ec524a-9b33-4567-b3c6-f1f0fab61126` & `27b8a338-d692-4009-8602-b3ddca2b93f6` (`assumed-role/LabRole`) | `08:46:43 → 08:46:49` (**6 s**) & `08:56:43 → 08:56:49` (**6 s**) | Cả 2 lượt đều kích hoạt tự động qua `LabRole` đạt **`Success`**, đối chiếu khớp sự kiện `SendCommand` trên **CloudTrail Event History** (`15:46:43` và `15:56:44 UTC+7`) | [sv1-w3-08-cw-dashboard-live.png](../evidence/week3/sv1-w3-08-cw-dashboard-live.png), [sv1-w3-09-edge-case-failure-sns-s3.png](../evidence/week3/sv1-w3-09-edge-case-failure-sns-s3.png), [sv1-w3-10-e2e-cloudtrail-cleanup.png](../evidence/week3/sv1-w3-10-e2e-cloudtrail-cleanup.png) |
| **Edge-case 1: Lỗi cú pháp `nginx` & `clean-disk` idempotent** (`simulate-nginx-config-error.sh`) | `381492048733` (SV1) | CloudTrail `Automation-915e4a2b-a47c-4fc2-a93d-7b392fd065f6` & `Automation-52cf1796-8073-4a5b-8e41-908d96149231` | `16:24:30` & `16:25:10 UTC+7` | Script [simulate-nginx-config-error.sh](../test-scripts/simulate-nginx-config-error.sh) chèn chỉ thị lỗi vào `/etc/nginx/conf.d/bad-test.conf` và dừng `nginx` để kích hoạt nhánh `onFailure` (`NotifyFailure` + `stderr` S3), sau đó chạy `restore` để xác nhận tự phục hồi; kết hợp kiểm tra `clean-disk` khi ổ đĩa đang sạch (`~23.3%`, idempotent, không xóa nhầm file hệ thống). Đối chiếu `SendCommand` trên CloudTrail | [simulate-nginx-config-error.sh](../test-scripts/simulate-nginx-config-error.sh), [sv1-w3-10-e2e-cloudtrail-cleanup.png](../evidence/week3/sv1-w3-10-e2e-cloudtrail-cleanup.png) |
| **Edge-case 2: `reboot-ec2` truyền sai `InstanceId` (`i-0000000000000000`)** | `452263576120` (SV2) | `b10e8609-66bc-4760-ba2c-b0a71a884edb` (`voclabs/24110327`) | `08:49:16 GMT` (`15:49:16 UTC+7`, **< 1 s**) | Bước 1 `RebootEC2Instance` báo **`Failed`** (`InvalidInstanceID.Malformed`); nhánh `onFailure` tự động chuyển sang Bước 2 `NotifyFailure` đạt **`Success`**; Bước 3 `NotifySuccess` giữ nguyên `Pending` (nhờ `isEnd: true`). Hộp thư `24110327@student.hcmute.edu.vn` nhận đúng email **`[Auto-Remediation][FAILED] reboot-ec2 on i-0000000000000000`** lúc `15:49` | [sv2-w3-04-reboot-failure-edge-case.png](../evidence/week3/sv2-w3-04-reboot-failure-edge-case.png), [sv2-w3-04b-reboot-failure-email.png](../evidence/week3/sv2-w3-04b-reboot-failure-email.png) |

---

## 4. Tóm tắt đối chiếu Security Hardening Checklist (5/5 lớp đạt)

*(Chi tiết đầy đủ câu lệnh kiểm chứng, output thực tế và 6 ghi nhận giới hạn AWS Learner Lab xem tại [docs/security-hardening.md](security-hardening.md))*

| # | Lớp bảo mật | Trạng thái | Tóm tắt bằng chứng thực nghiệm |
| :-: | :--- | :---: | :--- |
| 1 | **Network (SG Least-Privilege)** | **Đạt** | `auto-remediation-web-sg` (`sg-0041b9f751207bcb`) chỉ mở In `80` / Out `443`, không mở SSH `22`; quản trị 100% qua SSM Session Manager |
| 2 | **Compute (IMDSv2 & No `.pem`)** | **Đạt** | IMDSv1 trả **`401 Unauthorized`**, IMDSv2 (có token) trả **`200 OK`** (`i-0ed5503d4f89fa746`); dùng `LabInstanceProfile` (`sv1-w3-04b`) |
| 3 | **Storage (EBS Encryption)** | **Đạt** | Volume `vol-01497d100f4b5dce7` (`8 GiB gp3`): **`Encrypted: Yes`** (`DeleteOnTermination: true`) (`sv1-w3-04a`) |
| 4 | **S3 & SNS Security + Lifecycle** | **Đạt** | S3 bật BPA 4/4 `On`, SSE-S3 `AES256`, Policy `EnforceTLSOnly` (`Deny` `aws:SecureTransport: false` → HTTP trả `<Code>AccessDenied</Code>`), Lifecycle `30` ngày (`Enabled`); SNS chặn non-HTTPS và cho phép `cloudwatch.amazonaws.com` & `LabRole` publish (`sv1-w3-05a/b/c`) |
| 5 | **Config, Tags & Secret Hygiene** | **Đạt** | CWAgent config lưu trên SSM Parameter Store (`/auto-remediation/cwagent-config`); Tag Audit đủ `Project` & `Owner` (`sv1-w3-02`, `sv1-w3-06b`); quét Git (`git ls-files` & `git grep`) xác nhận **0 secret / key lộ** |
