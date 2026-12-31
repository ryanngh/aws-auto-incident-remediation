# Automated Incident Remediation with CloudWatch Alarm & SSM Automation

> **Môn học:** Cloud Computing (Đợt 2 – HK1 2026–2027)  
> **Nhóm lĩnh vực:** Monitoring & Operations  
> **Giảng viên hướng dẫn:** Huỳnh Xuân Phụng  
> **Thành viên nhóm:**
> - **SV1:** `Nguyễn Hữu Huynh` – `24110021` *(AWS Learner Lab `381492048733`, `us-east-1`)*
> - **SV2:** `Lê Thị Hồng Thảo` – `24110327` *(AWS Learner Lab `452263576120`, `us-east-1`)*
> **Video Demo:** [Xem Video Demo trên YouTube (live AWS)](https://youtu.be/0aHu6HDGoCI) — `https://youtu.be/0aHu6HDGoCI`

---

## 1. Giới thiệu đề tài

Hệ thống xây dựng cơ chế **tự phục hồi sự cố (self-healing)** trên AWS, được **IaC hóa 100% bằng 2 CloudFormation Stacks** (`auto-remediation-core` và `auto-remediation-monitoring`). Khi máy chủ EC2 (`nginx`) xảy ra sự cố, **CloudWatch Alarm** phát hiện, đẩy sự kiện qua **EventBridge** để kích hoạt **SSM Automation Runbook** xử lý tự động, ghi log thực thi (`stdout`/`stderr`) lên **Amazon S3**, giám sát trực quan qua **CloudWatch Dashboard** và gửi thông báo `[SUCCESS]` / `[FAILED]` qua **Amazon SNS**.

### 3 kịch bản tự động khắc phục & nhánh xử lý lỗi

| # | Sự cố (Incident) | Điều kiện phát hiện (CloudWatch Alarm) | Runbook SSM Automation | Thông báo & Audit |
| :-: | :--- | :--- | :--- | :--- |
| 1 | **Web bị sập** (`nginx` dừng) | `CWAgent / procstat_lookup_pid_count < 1` (`1` phút, `TreatMissingData: breaching`) | `restart-service` (`AWS-RunShellScript`: restart + verify HTTP 200) | SNS `[SUCCESS]`/`[FAILED]` + S3 `stdout`/`stderr` |
| 2 | **Ổ cứng sắp đầy** | `CWAgent / disk_used_percent > 80%` (`1` phút, phân vùng `/`) | `clean-disk` (`AWS-RunShellScript`: dọn file rác, `dnf clean`, `journalctl`) | SNS `[SUCCESS]`/`[FAILED]` + S3 `stdout`/`stderr` |
| 3 | **CPU quá tải kéo dài** | `AWS/EC2 / CPUUtilization > 80%` (`2/2` phút liên tiếp) | `reboot-ec2` (`ec2:RebootInstances` qua Control Plane API) | SNS `[SUCCESS]`/`[FAILED]` + CloudTrail Event History |
| + | **HTTP 5xx & Edge-case `onFailure`** | Metric Filter `nginx-5xx-count` (`AutoRemediation/Nginx`) & nhánh `onFailure → NotifyFailure` | Lỗi cấu hình `nginx` hoặc sai `InstanceId` → không lặp vô hạn, báo lỗi ngay | Email `[FAILED]` + file `stderr` trên S3 |

---

## 2. Kiến trúc hệ thống (v2: IaC & Security Hardening)

![AWS Auto-Incident Remediation Architecture v2](docs/diagram/architecture.png)

> File nguồn sơ đồ: [docs/diagram/architecture.drawio](docs/diagram/architecture.drawio)

### Kiến trúc 2 CloudFormation Stacks (Cross-Stack Exports)

| Stack Name | Template | Thành phần chính & lớp bảo mật |
| :--- | :--- | :--- |
| **`auto-remediation-core`** *(Stack 1)* | [infra/cloudformation/01-compute-security-storage.yaml](infra/cloudformation/01-compute-security-storage.yaml) | **Security Group** least-privilege (`In: 80`, `Out: 443`, không SSH `22`); **SSM Parameter Store** (`/auto-remediation/cwagent-config`); **EC2 `t3.micro` AL2023** (**IMDSv2 required**, **EBS `8 GiB gp3` Encrypted**, `LabInstanceProfile`, không `.pem`, `EnableDetailedMonitoring` mặc định `false`, `UserData` tự cài `nginx` + CWAgent); **S3 Bucket** (BPA 4/4 ON, SSE-S3 `AES256`, Policy ép HTTPS `aws:SecureTransport: false`, Lifecycle `30` ngày); **CloudWatch Log Group** (`/aws/ec2/auto-remediation/nginx`, retention `7` ngày); **SNS Standard Topic** (`remediation-alerts`, Topic Policy ép HTTPS + cho phép `cloudwatch.amazonaws.com` & `LabRole`). Xuất 4 Exports: `InstanceId`, `SNSTopicArn`, `OutputS3BucketName`, `LogGroupName`. |
| **`auto-remediation-monitoring`** *(Stack 2)* | [infra/cloudformation/02-monitoring-automation.yaml](infra/cloudformation/02-monitoring-automation.yaml) | Import tự động 4 Exports từ Stack 1 bằng `Fn::ImportValue`; **3 SSM Automation Documents** (`restart-service`, `clean-disk`, `reboot-ec2`, `schemaVersion: "0.3"`); **3 CloudWatch Alarms** (`alarm-nginx-down`, `alarm-high-disk`, `alarm-high-cpu`); **3 EventBridge Rules** (`LabRole`); **CloudWatch Metric Filter** (`nginx-5xx-count` → `AutoRemediation/Nginx/Nginx5xxCount`); **CloudWatch Dashboard** (`AutoRemediation-Dashboard`, 7 widgets). |

---

## 3. Quick Start: Triển khai bằng IaC (1 lệnh)

### Điều kiện tiên quyết
- Phiên **AWS Academy Learner Lab** đang hoạt động (`us-east-1` hoặc `us-west-2`), mở **AWS CloudShell** (hoặc máy đã cấu hình AWS CLI).
- Đảm bảo chưa có tài nguyên trùng tên tạo thủ công trước đó (nếu còn từ bản dựng tay, xóa trước để tránh `AlreadyExists`).

### Bước 1: Clone repo & chạy `infra/deploy.sh`
```bash
git clone https://github.com/ryanngh/aws-auto-incident-remediation.git
cd aws-auto-incident-remediation
chmod +x infra/deploy.sh infra/cleanup.sh

# Validate cả 2 template và deploy tuần tự Stack 1 -> Stack 2
./infra/deploy.sh
```

**Tùy chọn ghi đè biến môi trường (khi cần):**
```bash
# Bật Detailed Monitoring (1 phút) chỉ trong lúc test kịch bản High CPU
ENABLE_DETAILED_MONITORING=true ./infra/deploy.sh

# Tùy chỉnh OwnerTag, InstanceType hoặc email nhận cảnh báo
OWNER_TAG="24110021-NguyenHuuHuynh" \
INSTANCE_TYPE="t3.micro" \
ALERT_EMAIL_SV1="24110021@student.hcmute.edu.vn" \
ALERT_EMAIL_SV2="24110327@student.hcmute.edu.vn" \
./infra/deploy.sh
```

> Script [infra/deploy.sh](infra/deploy.sh) tự nhận `Account ID`, kiểm tra Region hợp lệ (`us-east-1`/`us-west-2`), tự lấy **Default VPC ID** truyền vào `VpcId` của Stack 1, chạy `aws cloudformation validate-template` cho cả 2 template, deploy `auto-remediation-core` → `auto-remediation-monitoring` và in ra `InstanceId`, `WebUrl`, `SNSTopicArn`, `S3 Log Bucket`, `DashboardUrl`.

### Bước 2: Xác nhận email SNS
- Sau khi deploy hoàn tất, cả 2 hộp thư (`ALERT_EMAIL_SV1` và `ALERT_EMAIL_SV2`) mở email từ **AWS Notifications** *(kiểm tra cả mục Spam)* và bấm **`Confirm subscription`**.
- Đợi ~2–3 phút để `UserData` hoàn tất cài `nginx` + `amazon-cloudwatch-agent` và đẩy metric `CWAgent` lên CloudWatch.

---

## 4. Verify: Kiểm thử nhanh hệ thống

### 4.1. Kiểm tra Web, Dashboard & Security Hardening
1. Mở `WebUrl` (`http://<PublicIP>`) từ output của `deploy.sh` → xác nhận trang `AWS Auto-Incident Remediation` trả về HTTP `200`.
2. Mở `DashboardUrl` (**CloudWatch → Dashboards → `AutoRemediation-Dashboard`**) → kiểm tra 7 widgets (`Alarms Status`, `CPU`, `Disk`, `Nginx PID`, `EventBridge Invocations`, `Nginx HTTP 5xx`, `Recent Nginx Logs`).
3. Kết nối EC2 qua **Systems Manager → Session Manager** (không dùng SSH) để kiểm tra nhanh IMDSv2:
   ```bash
   # IMDSv1 phải trả về HTTP 401 Unauthorized
   curl -i --connect-timeout 3 http://169.254.169.254/latest/meta-data/ || true

   # IMDSv2 (có token) trả về HTTP 200 OK + InstanceId
   TOKEN=$(curl -sS -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
   curl -i -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id
   ```

### 4.2. Chạy các kịch bản giả lập sự cố (trong SSM Session Manager)
```bash
# Kịch bản 1: Dead Service -> alarm-nginx-down -> restart-service
bash test-scripts/simulate-dead-service.sh

# Kịch bản 2: Full Disk (> 80%) -> alarm-high-disk -> clean-disk
bash test-scripts/simulate-full-disk.sh

# Kịch bản 3: High CPU (> 80% trong 2 phút, cần EnableDetailedMonitoring=true) -> reboot-ec2
bash test-scripts/simulate-high-cpu.sh

# Edge-case / Failure path: lỗi cú pháp nginx -> nhánh onFailure (NotifyFailure + stderr lên S3)
bash test-scripts/simulate-nginx-config-error.sh apply
# Sau khi xác nhận nhận email [FAILED] và log stderr trên S3, gỡ lỗi:
bash test-scripts/simulate-nginx-config-error.sh restore
```

---

## 5. Cleanup: Xóa sạch toàn bộ tài nguyên (Chi phí duy trì `$0`)

CloudFormation không thể xóa S3 bucket còn dữ liệu và không thể xóa Stack 1 khi Stack 2 còn đang `ImportValue`. Script [infra/cleanup.sh](infra/cleanup.sh) tự động xử lý đúng thứ tự:
1. Làm rỗng S3 bucket `auto-remediation-logs-<AccountID>-<Region>` (`aws s3 rm --recursive`).
2. Xóa Stack 2 (`auto-remediation-monitoring`) và chờ `DELETE_COMPLETE`.
3. Xóa Stack 1 (`auto-remediation-core`) và chờ `DELETE_COMPLETE`.
4. Kiểm tra lại trạng thái stacks sau khi xóa.

```bash
./infra/cleanup.sh
```

> **Lưu ý khi chỉ nghỉ giữa buổi (chưa muốn xóa stack):** tạm tắt action của `alarm-nginx-down` trước khi Stop EC2 để tránh `TreatMissingData: breaching` gửi cảnh báo giả, sau đó nhớ bật lại khi Start EC2:
> ```bash
> aws cloudwatch disable-alarm-actions --region us-east-1 --alarm-names alarm-nginx-down
> aws ec2 stop-instances --region us-east-1 --instance-ids <INSTANCE_ID>
> ```

---

## 6. Lưu ý tuân thủ AWS Academy Learner Lab

- **Region được phép:** chỉ triển khai tại `us-east-1` hoặc `us-west-2` (được kiểm tra cứng trong `deploy.sh` & `cleanup.sh`).
- **IAM:** Learner Lab chặn `iam:CreateRole` và `iam:CreateInstanceProfile` → không khai báo `AWS::IAM::Role` trong CloudFormation; tái sử dụng `LabInstanceProfile` (EC2) và `LabRole` (EventBridge Target & `AutomationAssumeRole`).
- **Compute & Storage:** EC2 `t3.nano` / `t3.micro` / `t3.small`, EBS `8 GiB gp3` (`≤ 100 GB`), bật `Encrypted: true` và `DeleteOnTermination: true`.
- **Chi phí & Dọn dẹp:** gắn đầy đủ tag `Project=aws-auto-incident-remediation` và `Owner=<MSSV>-<HoTen>` trên mọi tài nguyên hỗ trợ Tag; `EnableDetailedMonitoring` mặc định `false`; CloudWatch Log Group retention `7` ngày; S3 Lifecycle tự xóa log sau `30` ngày; chạy `./infra/cleanup.sh` sau buổi test để duy trì chi phí `$0`.
- **Audit & Giới hạn khác:** không bật CloudTrail đẩy sang CloudWatch Logs (Learner Lab cấm), đối chiếu qua **CloudTrail Event History** mặc định; kiểm tra Tags qua `aws resourcegroupstaggingapi get-resources` do Tag Editor UI bị chặn `resource-explorer:ListResourceTypes`.

---

## 7. Cấu trúc thư mục & Danh mục tài liệu (Tuần 1 – Tuần 4)

```text
aws-auto-incident-remediation/
├── README.md                                          # Hướng dẫn tổng quan, Deploy / Verify / Cleanup bằng IaC
├── .gitignore                                         # Chặn đẩy file nhạy cảm (.pem, .ppk, .env, .aws/credentials)
├── infra/
│   ├── cloudformation/
│   │   ├── 01-compute-security-storage.yaml           # Stack 1 (SV1): SG, EC2 hardening, Param Store, S3, SNS, Logs
│   │   └── 02-monitoring-automation.yaml              # Stack 2 (SV2): 3 Runbooks, 3 Alarms, 3 EB Rules, Filter, Dashboard
│   ├── deploy.sh                                      # Script validate + deploy Stack 1 -> Stack 2 bằng 1 lệnh
│   ├── cleanup.sh                                     # Script làm rỗng S3 + xóa Stack 2 -> Stack 1 về $0
│   ├── setup-sns-s3.sh                                # Script CLI Tuần 2 (bản tiền-IaC)
│   ├── setup-cloudwatch-alarms.sh                     # Script CLI Tuần 2 (bản tiền-IaC)
│   └── eventbridge-rules/                             # Event patterns JSON (Tuần 2)
├── runbooks/
│   ├── cloudwatch-agent-config.json                   # Cấu hình chuẩn CWAgent (disk, procstat, nginx logs)
│   ├── restart-service.yaml                           # SSM Automation Runbook 1 (Dead Service)
│   ├── clean-disk.yaml                                # SSM Automation Runbook 2 (Full Disk)
│   └── reboot-ec2.yaml                                # SSM Automation Runbook 3 (High CPU)
├── test-scripts/
│   ├── simulate-dead-service.sh                       # Giả lập dừng nginx
│   ├── simulate-full-disk.sh                          # Giả lập đầy ổ đĩa > 80%
│   ├── simulate-high-cpu.sh                           # Giả lập tải CPU > 80%
│   └── simulate-nginx-config-error.sh                 # Giả lập lỗi cú pháp nginx test nhánh onFailure (Tuần 3)
├── evidence/
│   ├── week1/                                         # Minh chứng Tuần 1 (13 ảnh)
│   ├── week2/                                         # Minh chứng Tuần 2 (28 ảnh)
│   ├── week3/                                         # Minh chứng Tuần 3 (IaC, Security, Dashboard, Edge-case, Cleanup)
│   ├── week4/                                         # Minh chứng Tuần 4 (Overall E2E, Security bổ sung, Cost & Cleanup Lab 1)
│   └── cost-cleanup/                                  # Minh chứng Cost Explorer & Cleanup Lab 2 (sv2-w4-*)
└── docs/
    ├── diagram/                                       # architecture.drawio, architecture.png & architecture.pdf (v2)
    ├── report/                                        # Báo cáo cuối kỳ (`P653_24110021_24110327_Final_Report.docx` & `.pdf`)
    ├── service-justification.md                       # Phân tích lựa chọn dịch vụ AWS (Tuần 1)
    ├── ec2-agents-notes.md                            # Ghi chú SSM Agent & CloudWatch Agent (Tuần 1)
    ├── automation-flow-notes.md                       # Ghi chú luồng tự động hóa (Tuần 1)
    ├── week2-test-results.md                          # Kết quả test E2E & đo MTTD/MTTR (Tuần 2)
    ├── week3-test-results.md                          # Kết quả tái dựng IaC, Dashboard & edge-case (Tuần 3)
    ├── week4-final-test-analysis.md                   # Tổng hợp & phân tích MTTD/MTTR, edge-case & Lab 2 Cost (Tuần 4)
    ├── cost-optimization-report.md                    # Báo cáo chi phí Cost Explorer, 6 biện pháp tối ưu & Cleanup 2 Lab (Tuần 4)
    ├── security-hardening.md                          # Báo cáo kiểm chứng 5 lớp bảo mật & giới hạn Lab (Tuần 3)
    ├── ai-usage-week1.md .. ai-usage-week4.md         # Nhật ký sử dụng AI từng tuần
    ├── ai-usage-consolidated.md                       # Tổng hợp AI Usage Appendix B 4 tuần & Bảng đóng góp 76.0h
    └── worklogs/                                      # Worklog cá nhân & tổng hợp từng tuần (Tuần 1 – Tuần 4)
```

### Tài liệu theo tuần
- **Tuần 1:** [Service Justification](docs/service-justification.md) · [EC2 Agents Notes](docs/ec2-agents-notes.md) · [Automation Flow Notes](docs/automation-flow-notes.md) · [Worklog Summary W1](docs/worklogs/week1-summary.md) · [AI Usage W1](docs/ai-usage-week1.md)
- **Tuần 2:** [Week 2 Test Results (MTTD/MTTR)](docs/week2-test-results.md) · [Worklog Summary W2](docs/worklogs/week2-summary.md) · [AI Usage W2](docs/ai-usage-week2.md)
- **Tuần 3:** [Architecture Diagram v2](docs/diagram/architecture.png) · [Security Hardening Report](docs/security-hardening.md) · [Week 3 Test Results](docs/week3-test-results.md) · [Worklog Summary W3](docs/worklogs/week3-summary.md) · [AI Usage W3](docs/ai-usage-week3.md) · [Stack 1 Template](infra/cloudformation/01-compute-security-storage.yaml) · [Stack 2 Template](infra/cloudformation/02-monitoring-automation.yaml) · [deploy.sh](infra/deploy.sh) · [cleanup.sh](infra/cleanup.sh)
- **Tuần 4:** [Final Test Analysis](docs/week4-final-test-analysis.md) · [Cost Optimization Report](docs/cost-optimization-report.md) · [Architecture PDF](docs/diagram/architecture.pdf) · [Final Report (DOCX)](docs/report/P653_24110021_24110327_Final_Report.docx) · [Final Report (PDF)](docs/report/P653_24110021_24110327_Final_Report.pdf) · [Consolidated AI Usage (4 Weeks)](docs/ai-usage-consolidated.md) · [Worklog W4 SV1](docs/worklogs/week4-sv1.md) · [Worklog Summary W4](docs/worklogs/week4-summary.md) · [AI Usage W4](docs/ai-usage-week4.md) · [Lab 1 Cost](evidence/week4/sv1-w4-cost-by-service.png) · [Lab 1 Cleanup](evidence/week4/sv1-w4-cleanup-verify.png) · [Lab 2 Cost](evidence/cost-cleanup/sv2-w4-cost-lab2.png) · [Lab 2 Cleanup](evidence/cost-cleanup/sv2-w4-cleanup-verify.png) · [Demo Video (YouTube)](https://youtu.be/0aHu6HDGoCI)
