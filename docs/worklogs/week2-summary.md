# WEEKLY WORKLOG - TUẦN 2 (TỔNG HỢP NHÓM)

> **Môn học:** Cloud Computing (Đợt 2 - HK1 2026-2027)  
> **Đề tài:** Automated Incident Remediation with CloudWatch Alarm & SSM Automation *(Monitoring & Operations)*  
> **Giảng viên hướng dẫn:** Huỳnh Xuân Phụng  
> **Tuần thực hiện:** Tuần 2 (`13/12/2026` đến `16/12/2026`)  
> **Thành viên nhóm:**
> - **SV1:** Nguyễn Hữu Huynh - `24110021` *(AWS Learner Lab: `381492048733`, Region: `us-east-1` - tài khoản tích hợp E2E chính)*
> - **SV2:** Lê Thị Hồng Thảo - `24110327` *(AWS Learner Lab: `452263576120`, Region: `us-east-1` - tài khoản unit-test độc lập)*

---

## 1. Chi tiết công việc thực hiện (Appendix A)

### 1.1. Công việc làm chung (Cả nhóm)

| Date | Student | Task performed | Hours | AWS services / resources | Evidence (link / file) | Problems & how solved |
| :--- | :--- | :--- | :---: | :--- | :--- | :--- |
| 13/12/2026 | Nguyễn Hữu Huynh 24110021 | Đọc nhận xét Tuần 1 của GVHD, họp nhóm cùng Hồng Thảo lập kế hoạch triển khai Tuần 2, chốt Lab `381492048733` làm môi trường tích hợp E2E chính và thống nhất quy ước tên 3 Runbooks, 3 Alarms, 3 EventBridge Rules | 1.0 | AWS Learner Lab, GitHub | Kế hoạch Tuần 2, quy ước đặt tên tài nguyên trên repo | Thống nhất phương án phối hợp trên 2 tài khoản Learner Lab: Hồng Thảo phát triển & unit-test độc lập trên `452263576120`, đồng bộ script/YAML qua Git để chạy E2E trên `381492048733` |
| 13/12/2026 | Lê Thị Hồng Thảo 24110327 | Đọc nhận xét Tuần 1 của GVHD, họp nhóm cùng Hữu Huynh lập kế hoạch triển khai Tuần 2, chốt chiến lược 2 tài khoản Lab và thống nhất cấu trúc 3 Runbooks (`restart-service`, `clean-disk`, `reboot-ec2`), 3 Alarms, 3 Rules | 1.0 | AWS Learner Lab, GitHub | Kế hoạch Tuần 2, quy ước đặt tên tài nguyên của nhóm | Giải quyết bài toán tách 2 tài khoản Lab ở Tuần 1 bằng cách chuẩn hóa script CLI để triển khai nhanh trên `381492048733` nhưng cả 2 thành viên vẫn đều hands-on trên AWS thật |
| **Subtotal** | **Cả nhóm** | **Tổng giờ việc làm chung** | **2.0** | *(1.0h/SV)* | | |

---

### 1.2. Công việc làm riêng - SV1: Nguyễn Hữu Huynh (`24110021`)

| Date | Task performed | Hours | AWS services / resources | Evidence (link / file) | Problems & how solved |
| :--- | :--- | :---: | :--- | :--- | :--- |
| 15/12/2026 | Sửa lỗi tên file ảnh Tuần 1 theo nhận xét của GVHD (`sv1-06-tag-editor.png .png` -> `sv1-06-tag-editor.png`) và rà soát, cập nhật `.gitignore` | 0.5 | GitHub | `evidence/week1/sv1-06-tag-editor.png`, `.gitignore`, commit `abcd146` | Phát hiện dòng `config` và `credentials` đứng độc lập trong `.gitignore` dễ bỏ qua nhầm file/thư mục cấu hình Tuần 2, đã đổi thành `.aws/config` và `.aws/credentials` |
| 15/12/2026 | Dựng EC2 `auto-remediation-web-app` (`t3.micro`, AL2023, EBS `8 GiB gp3`, `LabInstanceProfile`, gắn SG `auto-remediation-web-sg` và đủ Tag); cài `nginx` & `amazon-cloudwatch-agent`, viết `runbooks/cloudwatch-agent-config.json` và kiểm chứng metric `CWAgent` cùng CloudWatch Logs | 3.0 | EC2 (`i-0a8e732afe61d4cd8`), SG (`sg-07831078cd0518529`), IAM (`LabInstanceProfile`), SSM Session Manager, CloudWatch Metrics (`CWAgent`), CloudWatch Logs (`/aws/ec2/auto-remediation/nginx`) | `runbooks/cloudwatch-agent-config.json`, `evidence/week2/sv1-w2-01-ec2-cwagent-running.png` đến `sv1-w2-04-cloudwatch-logs.png`, commit `bb0fffb` | Ban đầu tạo file cấu hình bằng `nano` thiếu quyền ghi nên sửa bằng `sudo nano`; cấu hình `run_as_user: "root"` để đọc `/var/log/nginx/*.log` và `aggregation_dimensions: [["InstanceId"]]` để gom `disk_used_percent` & `procstat_lookup_pid_count` về đúng 1 dimension `InstanceId` |
| 16/12/2026 | Chạy `infra/setup-sns-s3.sh` (Hồng Thảo viết) trên CloudShell tạo SNS Topic `remediation-alerts` & S3 bucket `auto-remediation-logs-381492048733-us-east-1`; viết, triển khai và unit-test 2 SSM Automation Runbooks (`restart-service`, `clean-disk`) | 2.5 | CloudShell, SNS (`remediation-alerts`), S3 (`auto-remediation-logs-381492048733-us-east-1`), SSM Automation (`restart-service`, `clean-disk`), SSM Run Command, IAM (`LabRole`) | `runbooks/restart-service.yaml`, `runbooks/clean-disk.yaml`, `evidence/week2/sv1-w2-05-setup-sns-s3.png` đến `sv1-w2-10b-email-clean-disk-thao.jpg`, commit `3c0b557` | Xử lý ký tự xuống dòng CRLF bằng `sed -i 's/\r$//'` trên CloudShell; thêm `isEnd: true` ở cả `NotifySuccess` & `NotifyFailure` để tránh rơi nhánh, thêm `\|\| true` cho lệnh check `nginx`; cả 2 runbook chạy `Success` (6.53s và 3.91s), xuất log `stdout` lên S3 và gửi email đủ 2 hộp thư |
| 16/12/2026 | Triển khai Runbook `reboot-ec2` (Hồng Thảo viết), chạy `infra/setup-cloudwatch-alarms.sh` tạo 3 CloudWatch Alarms, dựng 3 EventBridge Rules gắn `LabRole`; chạy kiểm thử tự động E2E cả 3 kịch bản (`dead-service`, `full-disk`, `high-cpu`), thu thập CloudTrail & Stop EC2 | 2.5 | CloudWatch Alarms (`alarm-nginx-down`, `alarm-high-disk`, `alarm-high-cpu`), EventBridge (`rule-alarm-nginx-down`, `rule-alarm-high-disk`, `rule-alarm-high-cpu`), SSM Automation (`restart-service`, `clean-disk`, `reboot-ec2`), CloudTrail Event History, SNS, EC2 | `evidence/week2/sv1-w2-11a-cloudwatch-alarms-ok.png` đến `sv1-w2-17-ec2-stopped-cleanup.png`, commit `65d5c84` | Bật tạm Detailed Monitoring (`monitor-instances`) cho `alarm-high-cpu` (chu kỳ `60s`, `2/2` phút) và tắt lại (`unmonitor-instances`) + `Stop instance` cuối buổi; chọn `Use existing role -> LabRole` và bọc JSON dạng mảng `["..."]`; cả 3 kịch bản tự chạy `Success` bởi `LabRole` (`5.66s`, `3.98s`, `1.14s`) |
| 16/12/2026 | Kiểm tra toàn bộ 21 ảnh minh chứng Tuần 2 (full-screen, Account ID, Region `us-east-1`, giờ hệ thống), xuất timestamp gửi Hồng Thảo tổng hợp báo cáo test, hoàn thiện Worklog & phần AI Usage SV1 | 0.5 | AWS Console, GitHub | `docs/worklogs/week2-sv1.md`, `docs/ai-usage-week2.md`, commit `c616ef0` | Rà soát đủ ảnh full-screen (Account ID, Region `us-east-1`, ngày/giờ) và xuất bảng `DescribeAutomationExecutions` làm bằng chứng E2E chạy bằng `LabRole` |
| **Subtotal** | **Tổng giờ việc làm riêng SV1** *(+ 1.0h việc chung = **10.0h**)* | **9.0** | | | |

---

### 1.3. Công việc làm riêng - SV2: Lê Thị Hồng Thảo (`24110327`)

| Date | Task performed | Hours | AWS services / resources | Evidence (link / file) | Problems & how solved |
| :--- | :--- | :---: | :--- | :--- | :--- |
| 16/12/2026 | Sửa 2 lỗi nhỏ Tuần 1 trong `docs/automation-flow-notes.md` (bỏ `Environment=dev`, sửa `IAM Consol` -> `IAM Console`); viết `infra/setup-sns-s3.sh` (tự lấy `ACCOUNT_ID`, tạo SNS Standard Topic + subscribe 2 email, tạo S3 Bucket Block Public Access + SSE-S3 + Tags); confirm email SNS của Hữu Huynh | 1.0 | IAM/STS, SNS (`remediation-alerts`), S3 (`auto-remediation-logs-452263576120-us-east-1`), CloudShell | `docs/automation-flow-notes.md`, `infra/setup-sns-s3.sh`, commit `520e0bd` | Xử lý quy định S3 API ở `us-east-1` không truyền `LocationConstraint` và thiết kế script idempotent để chạy an toàn trên cả Lab `452263576120` lẫn Lab Hữu Huynh (`381492048733`) |
| 16/12/2026 | Viết Runbook #3 `runbooks/reboot-ec2.yaml` (`aws:executeAwsApi` gọi `ec2:RebootInstances` + `sns:Publish` có `isEnd: true`); thực hành trên Lab `452263576120`: launch EC2 test `auto-remediation-test-sv2`, tạo Document `reboot-ec2`, unit-test bằng `LabRole`, check CloudTrail và **Terminate** EC2 test | 2.0 | EC2 (`i-07a2c43d44bb7c044`), IAM (`LabRole`, `LabInstanceProfile`), SSM Automation (`reboot-ec2`), SNS (`remediation-alerts`), CloudTrail Event History | `runbooks/reboot-ec2.yaml`, `evidence/week2/sv2-w2-01-reboot-runbook-exec.png`, `sv2-w2-01a/b`, `sv2-w2-02-sv2-cloudtrail-reboot.png`, `sv2-w2-03-sv2-ec2-terminated.png`, commit `f7e2497`, `4649ca1` | Chọn Security Group `default` cho EC2 test (không mở SSH 22, không sinh SG rác); CloudTrail trễ vài phút (`12:04:59` -> thấy ở `12:13`), đối chiếu khớp Execution ID `f21ca5cb-...` với `StartAutomationExecution` & `RebootInstances` rồi Terminate EC2 ngay |
| 16/12/2026 | Viết & rút gọn `infra/setup-cloudwatch-alarms.sh` tạo 3 CloudWatch Alarms gắn SNS + Tags; viết 3 EventBridge Event Pattern JSON + `README.md`; chạy test trên CloudShell Lab `452263576120`, test `set-alarm-state` (`ALARM`) nhận email Direct SNS Alert rồi xóa 3 alarm test | 2.5 | CloudWatch Alarms (`alarm-nginx-down`, `alarm-high-disk`, `alarm-high-cpu`), EventBridge (Event Patterns), SNS (`remediation-alerts`), CloudShell | `infra/setup-cloudwatch-alarms.sh`, `infra/eventbridge-rules/*.json`, `infra/eventbridge-rules/README.md`, `evidence/week2/sv2-w2-04-alarm-test-state.png`, `sv2-w2-05-sv2-sns-e2e-inbox.png`, commit `4649ca1` | Quan sát thực tế `alarm-nginx-down` tự chuyển `INSUFFICIENT_DATA -> ALARM` sau 1 phút do `TreatMissingData=breaching`, còn Disk/CPU (`notBreaching`) không báo giả; tách riêng Target Input JSON của `reboot-ec2` không truyền `OutputS3BucketName` cho Hữu Huynh |
| 16/12/2026 | Viết 3 script giả lập sự cố `test-scripts/simulate-dead-service.sh`, `simulate-full-disk.sh`, `simulate-high-cpu.sh` bàn giao cho Hữu Huynh chạy kiểm thử E2E trên Lab `381492048733` | 1.5 | Bash / Linux (EC2 Amazon Linux 2023), GitHub | `test-scripts/simulate-dead-service.sh`, `test-scripts/simulate-full-disk.sh`, `test-scripts/simulate-high-cpu.sh`, commit `3091d3f` | Trên AL2023, `/tmp` mặc định là `tmpfs` (RAM) nên thêm kiểm tra `df -T /tmp` tự chuyển ghi `/var/log/test-fill-disk.log` (khớp `clean-disk.yaml`) kèm chốt an toàn `<= 92%`; `simulate-high-cpu.sh` có fallback `yes > /dev/null &` kèm `trap` dọn tiến trình |
| 16/12/2026 | Tổng hợp kết quả E2E tại `docs/week2-test-results.md`, hoàn thiện `docs/worklogs/week2-sv2.md`, cập nhật Phần 2 `docs/ai-usage-week2.md`, tổng hợp `docs/worklogs/week2-summary.md` và rà soát toàn bộ link/ảnh minh chứng Tuần 2 trước khi nộp | 1.5 | AWS Console, GitHub | `docs/week2-test-results.md`, `docs/worklogs/week2-sv2.md`, `docs/ai-usage-week2.md`, `docs/worklogs/week2-summary.md`, commit `a3fe1c8` | Đối chiếu khớp `Executed by = assumed-role/LabRole` giữa CLI, CloudWatch, CloudTrail và email SNS; kiểm tra dọn sạch tài nguyên trên cả 2 tài khoản Lab (EC2 đã Stop/Terminate, đã xóa alarm test) |
| **Subtotal** | **Tổng giờ việc làm riêng SV2** *(+ 1.0h việc chung = **9.5h**)* | **8.5** | | | |

---

## 2. Tổng kết số giờ & bàn giao Tuần 2

| Sinh viên | Giờ làm chung | Giờ làm riêng | Tổng giờ Tuần 2 | Yêu cầu (>= 8.0h/SV) |
| :--- | :---: | :---: | :---: | :---: |
| **Nguyễn Hữu Huynh** (`24110021` - SV1) | 1.0 | 9.0 | **10.0** | Đạt |
| **Lê Thị Hồng Thảo** (`24110327` - SV2) | 1.0 | 8.5 | **9.5** | Đạt |
| **Tổng cả nhóm** | **2.0** | **17.5** | **19.5** | **Đạt** |

### Danh mục sản phẩm Checkpoint Tuần 2

- **Khắc phục triệt để nhận xét Tuần 1:** sửa tên file `evidence/week1/sv1-06-tag-editor.png`, cập nhật `.gitignore`, sửa `docs/automation-flow-notes.md` (commit `abcd146`, `520e0bd`).
- **Script hạ tầng & EventBridge Patterns:** `infra/setup-sns-s3.sh`, `infra/setup-cloudwatch-alarms.sh`, `infra/eventbridge-rules/rule-alarm-nginx-down.json`, `rule-alarm-high-disk.json`, `rule-alarm-high-cpu.json`, `README.md`.
- **CloudWatch Agent & 3 SSM Automation Runbooks (`schemaVersion: "0.3"`):** `runbooks/cloudwatch-agent-config.json`, `runbooks/restart-service.yaml`, `runbooks/clean-disk.yaml`, `runbooks/reboot-ec2.yaml`.
- **3 script giả lập sự cố:** `test-scripts/simulate-dead-service.sh`, `test-scripts/simulate-full-disk.sh`, `test-scripts/simulate-high-cpu.sh`.
- **Kết quả kiểm thử E2E (100% tự động qua `LabRole`):** `docs/week2-test-results.md` (`restart-service`: **5.66s**, `clean-disk`: **3.98s**, `reboot-ec2`: **1.14s**).
- **Minh chứng tài nguyên & kiểm thử (`us-east-1`, 28 ảnh):** `evidence/week2/sv1-w2-01` đến `sv1-w2-17` (21 ảnh của Hữu Huynh) và `evidence/week2/sv2-w2-01` đến `sv2-w2-05` (7 ảnh của Hồng Thảo).
- **Worklog cá nhân & tổng hợp:** `docs/worklogs/week2-sv1.md`, `docs/worklogs/week2-sv2.md`, `docs/worklogs/week2-summary.md`.
- **Nhật ký sử dụng AI chi tiết:** `docs/ai-usage-week2.md`.

---

## 3. Khai báo sử dụng AI - Tuần 2 (Appendix B)

> Chi tiết đầy đủ công cụ AI, prompt, nội dung AI gợi ý và quá trình tự kiểm chứng trên AWS thật của cả 2 thành viên được lưu tại `docs/ai-usage-week2.md`.
