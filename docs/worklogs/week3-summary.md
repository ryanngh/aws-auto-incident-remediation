# WEEKLY WORKLOG - TUẦN 3 (TỔNG HỢP NHÓM)

> **Môn học:** Cloud Computing (Đợt 2 - HK1 2026-2027)  
> **Đề tài:** Automated Incident Remediation with CloudWatch Alarm & SSM Automation *(Monitoring & Operations)*  
> **Giảng viên hướng dẫn:** Huỳnh Xuân Phụng  
> **Tuần thực hiện:** Tuần 3 (`17/12/2026` đến `25/12/2026`)  
> **Thành viên nhóm:**
> - **SV1:** Nguyễn Hữu Huynh - `24110021` *(AWS Learner Lab: `381492048733`, Region: `us-east-1` – Stack 1 lõi, Security Hardening, tích hợp E2E & Dashboard live)*
> - **SV2:** Lê Thị Hồng Thảo - `24110327` *(AWS Learner Lab: `452263576120`, Region: `us-east-1` – Stack 2 Monitoring/Dashboard, script `deploy.sh`/`cleanup.sh`, tái dựng sạch, sơ đồ v2 & tổng hợp báo cáo)*

---

## 1. Chi tiết công việc thực hiện (Appendix A)

### 1.1. Công việc làm chung (Cả nhóm)

| Date | Student | Task performed | Hours | AWS services / resources | Evidence (link / file) | Problems & how solved |
| :--- | :--- | :--- | :---: | :--- | :--- | :--- |
| 21/12/2026 | Nguyễn Hữu Huynh (`24110021`) | Đọc nhận xét Tuần 2 của GVHD, họp nhóm cùng Hồng Thảo chốt kiến trúc 2 CloudFormation Stacks (`auto-remediation-core` & `auto-remediation-monitoring`), danh mục 5 lớp Security Hardening, 4 Cross-Stack Exports và kịch bản test edge-case | 1.0 | AWS Learner Lab, GitHub | Kế hoạch triển khai Tuần 3 | Tách rõ phạm vi 2 Stack để cả 2 thành viên code song song không xung đột Git và cùng thực hành tái dựng sạch trên cả 2 Lab account |
| 21/12/2026 | Lê Thị Hồng Thảo (`24110327`) | Đọc nhận xét Tuần 2 của GVHD, họp nhóm cùng Hữu Huynh chốt thiết kế 2 CloudFormation Stacks, tên 4 Cross-Stack Exports, bố cục `AutoRemediation-Dashboard` và phương án nhập trực tiếp báo cáo vào khung website | 1.0 | AWS Learner Lab, GitHub | Kế hoạch triển khai Tuần 3 | Thống nhất quy tắc mỗi hạng mục có commit riêng kèm ảnh full-screen, đảm bảo đủ 100% tiêu chí Rubric Tuần 3 |
| **Subtotal** | **Cả nhóm** | **Tổng giờ việc làm chung** | **2.0** | *(1.0h/SV)* | | |

---

### 1.2. Công việc làm riêng - SV1: Nguyễn Hữu Huynh (`24110021`)

*(Chi tiết xem tại [week3-sv1.md](week3-sv1.md); đồng bộ các commit: `b2e683e`, `0b6c62d`, `16c0b2c`, `cbd2819`)*

| Date | Task performed | Hours | AWS services / resources | Evidence (link / file) | Problems & how solved |
| :--- | :--- | :---: | :--- | :--- | :--- |
| 23/12/2026 | Viết CloudFormation Stack 1 (`infra/cloudformation/01-compute-security-storage.yaml`: SG least-privilege, SSM Parameter Store `/auto-remediation/cwagent-config`, EC2 AL2023 ép IMDSv2 + EBS `8 GiB gp3` Encrypted + `UserData`, S3 BPA + SSE-S3 + HTTPS-only + Lifecycle `30` ngày, CW Log Group, SNS Topic Policy ép HTTPS); dọn tài nguyên thủ công Tuần 2 và deploy thành công trên Lab `381492048733` | 3.0 | CloudFormation (`auto-remediation-core`), EC2 (`i-0ed5503d4f89fa746`), SG (`sg-0041b9f751207bcb`), SSM Parameter Store, S3, SNS, CloudWatch Logs | `infra/cloudformation/01-compute-security-storage.yaml`, `evidence/week3/sv1-w3-01-cfn-stack1-complete.png`, `sv1-w3-02-ssm-param-cwagent.png`, `sv1-w3-03-ec2-userdata-cwagent.png`, commit `b2e683e` | Dùng `${!aws:InstanceId}` trong `!Sub` của Parameter Store để giữ nguyên biến cho CloudWatch Agent; thêm vòng lặp retry 3 lần trong `UserData` khi fetch config từ SSM; xóa tài nguyên dựng tay Tuần 2 trước khi deploy để tránh `AlreadyExists` |
| 23/12/2026 | Đồng bộ tên Export (`${CoreStackName}-*`) và tối ưu FilterPattern `nginx-5xx-count` trong Stack 2; kiểm chứng thực nghiệm đủ 5 lớp bảo mật (IMDSv1 trả `401` / IMDSv2 trả `200`, EBS `Encrypted: Yes`, S3 BPA + Lifecycle + HTTP trả `AccessDenied`, Tag Audit qua CLI & quét secret Git = 0) và viết báo cáo `docs/security-hardening.md` | 2.5 | EC2 (IMDSv2, EBS KMS), S3 (BPA, Policy, Lifecycle), SSM Session Manager, Resource Groups Tagging API, GitHub | `docs/security-hardening.md`, `evidence/week3/sv1-w3-04a-ebs-encrypted.png`, `sv1-w3-04b-imdsv2-check.png`, `sv1-w3-05a/b/c`, `sv1-w3-06b-tags-audit.png`, commit `0b6c62d`, `16c0b2c` | Learner Lab chặn Tag Editor UI (`resource-explorer:ListResourceTypes`) nên kiểm chứng tag bằng `aws resourcegroupstaggingapi get-resources` và ghi nhận trung thực 6 giới hạn Learner Lab trong `docs/security-hardening.md` |
| 23/12/2026 | Deploy Stack 2 (`auto-remediation-monitoring`, 11 resources) trên Lab `381492048733`; kiểm thử tích hợp IaC E2E (chụp `AutoRemediation-Dashboard` live khi `nginx` dừng → `alarm-nginx-down` đỏ `ALARM`), viết `test-scripts/simulate-nginx-config-error.sh` kiểm thử nhánh lỗi `onFailure` & đối chiếu CloudTrail Event History (`SendCommand`) | 2.5 | CloudFormation (`auto-remediation-monitoring`), CloudWatch Dashboard, SSM Automation (`restart-service`), EventBridge (`LabRole`), CloudTrail Event History | `test-scripts/simulate-nginx-config-error.sh`, `evidence/week3/sv1-w3-07-cfn-stack2-complete.png`, `sv1-w3-08-cw-dashboard-live.png`, `sv1-w3-09-edge-case-failure-sns-s3.png`, `sv1-w3-10-e2e-cloudtrail-cleanup.png`, commit `cbd2819` | Xác nhận 2 lượt `restart-service` tự chạy qua `LabRole` thành công trong 6 giây (`b4ec524a-...`, `27b8a338-...`) và đối chiếu khớp các sự kiện `SendCommand` trên CloudTrail Event History (`15:46`, `15:56`, `16:24`, `16:25`) |
| 25/12/2026 | Hoàn thiện `docs/worklogs/week3-sv1.md`, điền Phần 1 trong `docs/ai-usage-week3.md`, đồng bộ `docs/worklogs/week3-summary.md` & `README.md`, rà soát chéo báo cáo tổng hợp Tuần 3, 19 ảnh trong `evidence/week3/` và kiểm tra trạng thái dừng/dọn tài nguyên & Billing trên Lab `381492048733` | 1.0 | AWS Console, GitHub | `docs/worklogs/week3-sv1.md`, `docs/ai-usage-week3.md`, `docs/worklogs/week3-summary.md`, `README.md` | Xác nhận đồng nhất số liệu giữa báo cáo bảo mật, ảnh minh chứng, worklog cá nhân và báo cáo tổng hợp trước khi nộp |
| **Subtotal** | **Tổng giờ việc làm riêng SV1** *(+ 1.0h việc chung = **10.0h**)* | **9.0** | | | |

---

### 1.3. Công việc làm riêng - SV2: Lê Thị Hồng Thảo (`24110327`)

| Date | Task performed | Hours | AWS services / resources | Evidence (link / file) | Problems & how solved |
| :--- | :--- | :---: | :--- | :--- | :--- |
| 23/12/2026 | Viết CloudFormation Stack 2 (`infra/cloudformation/02-monitoring-automation.yaml`: 3 SSM Runbooks, 3 Alarms, 3 EventBridge Rules dùng `LabRole`, Metric Filter `nginx-5xx-count`, Dashboard `AutoRemediation-Dashboard` 7 widgets); validate thành công cả Stack 1 & Stack 2 trên CloudShell Lab `452263576120` | 2.5 | CloudFormation, SSM Automation, CloudWatch Alarms/Dashboard/Logs, EventBridge, CloudShell | `infra/cloudformation/02-monitoring-automation.yaml`, `evidence/week3/sv2-w3-01-cfn-validate-templates.png`, commit `89bfa23`, `4e933a4` | Đồng bộ tên Export `${CoreStackName}-*` với Stack 1 của SV1 và chạy lại `validate-template --no-cli-pager` xác nhận PASS cả 2 template trên cùng 1 ảnh |
| 23/12/2026 | Viết 2 script 1 lệnh `infra/deploy.sh` & `infra/cleanup.sh`; chạy kiểm chứng tái dựng sạch 100% trên Lab `452263576120`, kiểm tra Dashboard & 3 Alarms (`OK`), test edge-case `reboot-ec2` sai `InstanceId` (`i-0000000000000000` → `NotifyFailure: Success` + email `[FAILED]`), rồi chạy `./infra/cleanup.sh` xóa sạch về `DELETE_COMPLETE` (`$0`) | 2.0 | CloudFormation, EC2 (`i-0b61ae0254edbf281`), S3, SNS, SSM Automation, CloudWatch Dashboard, CloudShell | `infra/deploy.sh`, `infra/cleanup.sh`, `evidence/week3/sv2-w3-02` đến `sv2-w3-05`, commit `5ca7f52` | Bổ sung tự dò Default VPC (`VpcId`) trong `deploy.sh`; xử lý xác nhận đúng email SNS của Lab `452263576120` để nhận email `[FAILED]`; `cleanup.sh` làm rỗng S3 trước nên không bị `DELETE_FAILED` |
| 23/12/2026 | Cập nhật sơ đồ kiến trúc v2 (`docs/diagram/architecture.drawio`, `architecture.png`) và nâng cấp `README.md` (hướng dẫn Quick Start Deploy / Verify / Cleanup bằng IaC & lưu ý Learner Lab) | 1.5 | Draw.io, Markdown, GitHub | `docs/diagram/architecture.drawio`, `docs/diagram/architecture.png`, `README.md`, commit `a811307` | Đối chiếu từng thành phần trong sơ đồ v2 & `README.md` khớp 100% với 2 file CloudFormation template đã triển khai |
| 25/12/2026 | Tổng hợp `docs/week3-test-results.md`, hoàn thiện `docs/worklogs/week3-sv2.md`, `docs/ai-usage-week3.md`, `docs/worklogs/week3-summary.md`; rà soát 19 ảnh trong `evidence/week3/` và chuẩn bị nội dung báo cáo Tuần 3 bàn giao SV1 nộp lên khung website môn học | 2.5 | AWS Console, GitHub | `docs/week3-test-results.md`, `docs/worklogs/week3-sv2.md`, `docs/worklogs/week3-summary.md`, `docs/ai-usage-week3.md`, commit `ea3b8e1` | Đối chiếu chéo toàn bộ Execution ID, timestamp, commit hash và đường dẫn ảnh Markdown đảm bảo 0 link gãy trước khi bàn giao SV1 nộp lên website |
| **Subtotal** | **Tổng giờ việc làm riêng SV2** *(+ 1.0h việc chung = **9.5h**)* | **8.5** | | | |

---

## 2. Tổng kết số giờ & bàn giao Tuần 3

| Sinh viên | Giờ làm chung | Giờ làm riêng | Tổng giờ Tuần 3 | Yêu cầu (>= 8.0h/SV) |
| :--- | :---: | :---: | :---: | :---: |
| **Nguyễn Hữu Huynh** (`24110021` - SV1) | 1.0 | 9.0 | **10.0** | Đạt |
| **Lê Thị Hồng Thảo** (`24110327` - SV2) | 1.0 | 8.5 | **9.5** | Đạt |
| **Tổng cả nhóm** | **2.0** | **17.5** | **19.5** | **Đạt** |

### Danh mục sản phẩm Checkpoint Tuần 3

- **IaC 2 CloudFormation Stacks & Script 1 lệnh:** `infra/cloudformation/01-compute-security-storage.yaml` (`b2e683e`), `infra/cloudformation/02-monitoring-automation.yaml` (`89bfa23`, `0b6c62d`), `infra/deploy.sh`, `infra/cleanup.sh` (`5ca7f52`).
- **Bảo mật (5 lớp Security Hardening & tuân thủ Learner Lab):** `docs/security-hardening.md` (`16c0b2c`).
- **Giám sát & Kiểm thử E2E / Edge-case:** `AutoRemediation-Dashboard`, Metric Filter `nginx-5xx-count`, `test-scripts/simulate-nginx-config-error.sh` (`cbd2819`), `docs/week3-test-results.md`.
- **Sơ đồ kiến trúc v2 & Tài liệu hướng dẫn:** `docs/diagram/architecture.drawio`, `docs/diagram/architecture.png`, `README.md` (`a811307`).
- **Minh chứng thực nghiệm (`us-east-1`, 19 ảnh full-screen):** `evidence/week3/sv1-w3-01` đến `sv1-w3-10` (13 ảnh của Hữu Huynh) và `evidence/week3/sv2-w3-01` đến `sv2-w3-05` (6 ảnh của Hồng Thảo).
- **Worklog & Khai báo AI:** `docs/worklogs/week3-sv1.md`, `docs/worklogs/week3-sv2.md`, `docs/worklogs/week3-summary.md`, `docs/ai-usage-week3.md` (bản SV2 & tổng hợp: `ea3b8e1`).

---

## 3. Khai báo sử dụng AI - Tuần 3 (Appendix B)

> Chi tiết đầy đủ công cụ AI, prompt, nội dung AI tạo ra và quá trình tự kiểm chứng trên AWS thật của nhóm được lưu tại [docs/ai-usage-week3.md](../ai-usage-week3.md).
