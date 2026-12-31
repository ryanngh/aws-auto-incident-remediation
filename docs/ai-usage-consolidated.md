# Phụ lục B – Tổng hợp Khai báo Sử dụng AI & Đóng góp Nhóm (Tuần 1 – Tuần 4)

> **Môn học:** Cloud Computing (Đợt 2 – HK1 2026–2027)  
> **Đề tài:** Automated Incident Remediation with CloudWatch Alarm & SSM Automation *(Monitoring & Operations)*  
> **Giảng viên hướng dẫn:** Huỳnh Xuân Phụng  
> **Repository:** `https://github.com/ryanngh/aws-auto-incident-remediation`  
> **Nhóm thực hiện:**  
> - **SV1:** Nguyễn Hữu Huynh – `24110021` *(Lab `381492048733`, `us-east-1`)*  
> - **SV2:** Lê Thị Hồng Thảo – `24110327` *(Lab `452263576120`, `us-east-1`)*  

---

## 1. Bảng tổng hợp Khai báo Sử dụng AI (Appendix B – 4 tuần)

*(Chi tiết prompt, đoạn mã gợi ý và quá trình kiểm chứng từng tuần được lưu tại [ai-usage-week1.md](ai-usage-week1.md), [ai-usage-week2.md](ai-usage-week2.md), [ai-usage-week3.md](ai-usage-week3.md) và [ai-usage-week4.md](ai-usage-week4.md).)*

| Tuần | Thành viên | Hạng mục công việc | Công cụ AI | Nội dung đã hỏi / nhờ hỗ trợ | Cách sinh viên kiểm chứng & điều chỉnh trên AWS thật |
| :-: | :--- | :--- | :--- | :--- | :--- |
| **1** | SV1 (`24110021`) | Cấu hình `.gitignore` bảo vệ secrets | Google Gemini | Gợi ý các mẫu file nhạy cảm trên AWS Learner Lab cần chặn đẩy lên Git (`.pem`, `.ppk`, `.aws/`, `*.tfstate`) | Rà soát từng nhóm luật, đưa vào `.gitignore` (`commit 0cb2b57`), sửa dòng `config`/`credentials` sang `.aws/config` & `.aws/credentials` ở Tuần 2 (`abcd146`); kiểm tra `git status` trước mỗi lần push |
| **1** | SV1 (`24110021`) | Xử lý lỗi SCP chặn Tag Editor UI | Google Gemini | Giải thích lỗi `explicit deny in a service control policy` khi mở Tag Editor và tìm lệnh CLI thay thế | Tự chạy `aws resourcegroupstaggingapi get-resources` trong SSM Session Manager trên `i-092a701ad200b3c2e`, xác nhận đủ 3 tài nguyên & tag (`sv1-06-tag-editor.png`) |
| **1** | SV2 (`24110327`) | Tìm hiểu mẫu SSM Automation Runbook YAML & `LabRole` | Google Gemini | Giải thích sự khác biệt `aws:runCommand` vs `aws:executeAwsApi` và mẫu `schemaVersion: "0.3"` gửi SNS | Tự bổ sung `OutputS3BucketName`, nhánh `NotifySuccess`/`NotifyFailure` vào `docs/automation-flow-notes.md`; tự kiểm tra Trust Policy của `LabRole` trên IAM Console và test SNS/S3 trên Lab `452263576120` (`sv2-01` → `sv2-06`) |
| **2** | SV1 (`24110021`) | Cấu hình `runbooks/cloudwatch-agent-config.json` | Google Gemini | Viết cấu hình CWAgent thu thập `disk_used_percent` (`/`), `procstat` (`nginx`), `aggregation_dimensions: [["InstanceId"]]` và nginx logs | Tự cài trên EC2 `i-0a8e732afe61d4cd8`, chạy `amazon-cloudwatch-agent-ctl -a fetch-config` (`Configuration validation succeeded`), kiểm tra metric `CWAgent` & Logs thật trên Console (`sv1-w2-01` → `sv1-w2-04`) |
| **2** | SV1 (`24110021`) | Runbooks `restart-service.yaml` & `clean-disk.yaml` | Google Gemini | Gợi ý 2 runbook `aws:runCommand` lưu log lên S3 và thông báo `onSuccess`/`onFailure` qua SNS có `isEnd: true` | Tự triển khai Document trên SSM, tự unit-test bằng dừng `nginx` & tạo file rác `200MB` (6.53s và 3.91s), đối chiếu log S3 & email 2 hộp thư (`sv1-w2-06` → `sv1-w2-10b`) |
| **2** | SV2 (`24110327`) | Script `setup-cloudwatch-alarms.sh` & EventBridge Patterns | Google Gemini | Viết script tạo 3 CloudWatch Alarms (`TreatMissingData` phù hợp) và 3 Event Pattern JSON cho EventBridge | Tự rút gọn script cho dễ kiểm soát (`4649ca1`), chạy thực nghiệm trên CloudShell Lab `452263576120`, test `set-alarm-state` nhận Direct SNS Alert (`sv2-w2-04`, `sv2-w2-05`) rồi xóa alarm test |
| **2** | SV2 (`24110327`) | Runbook `reboot-ec2.yaml` & 3 script `test-scripts/simulate-*.sh` | Google Gemini | Viết runbook gọi `ec2:RebootInstances` (`isEnd: true`) và 3 script giả lập sự cố có chốt an toàn ổ đĩa `<= 92%` (xử lý `tmpfs` trên AL2023) | Tự tạo Document `reboot-ec2`, launch EC2 test `i-07a2c43d44bb7c044`, unit-test `Success` (~1s), đối chiếu CloudTrail rồi Terminate EC2 (`sv2-w2-01` → `sv2-w2-03`); bàn giao `test-scripts/` cho SV1 chạy E2E thành công cả 3 kịch bản |
| **3** | SV1 (`24110021`) | CloudFormation Stack 1 (`01-compute-security-storage.yaml`) | Google Gemini | Thiết kế Stack 1 áp dụng 5 lớp bảo mật (IMDSv2, EBS Encrypted, S3 TLS-only + Lifecycle 30 ngày, SNS Policy, Parameter Store) và sửa lỗi `SecurityGroupEgress without VpcId` | Tinh gọn comment, bổ sung `VpcId`, deploy `CREATE_COMPLETE` trên Lab `381492048733` (`i-0ed5503d4f89fa746`, `b2e683e`), tự kiểm chứng thực nghiệm đủ 5 lớp bảo mật & viết `docs/security-hardening.md` (`sv1-w3-01` → `sv1-w3-06b`, `16c0b2c`) |
| **3** | SV1 (`24110021`) | Script `simulate-nginx-config-error.sh` (`onFailure` test) | Google Gemini | Viết script 2 chế độ `apply`/`restore` tạo lỗi cú pháp `nginx` để test nhánh `NotifyFailure` | Tự chạy `bash -n`, triển khai trên `i-0ed5503d4f89fa746`, kiểm tra `Executed steps` (`RestartNginx: Failed` → `NotifyFailure: Success`), đối chiếu email `[FAILED]`, log `stderr` S3 & CloudTrail (`sv1-w3-07` → `sv1-w3-10`, `cbd2819`) |
| **3** | SV2 (`24110327`) | Tra cứu cú pháp `MetricFilter` & `DashboardBody` (Stack 2) | Google Gemini | Tham khảo cú pháp `AWS::Logs::MetricFilter` (lọc `5xx`) và `!Sub` + `Fn::ImportValue` trong `AWS::CloudWatch::Dashboard` | Tự ghép 3 Runbooks, 3 Alarms, 3 Rules từ Tuần 2 vào `02-monitoring-automation.yaml`, đồng bộ `CoreStackName` với SV1 (`0b6c62d`), tự chạy `validate-template` PASS cả 2 Stack trên CloudShell (`sv2-w3-01`, `89bfa23`, `4e933a4`) |
| **3** | SV2 (`24110327`) | Tham khảo lấy Default VPC & làm rỗng S3 trong `deploy.sh`/`cleanup.sh` | Google Gemini | Tham khảo lệnh lấy Default VPC ID và thứ tự làm rỗng S3 + xóa Stack 2 → Stack 1 tránh `DELETE_FAILED` | Tự hoàn thiện `infra/deploy.sh` & `infra/cleanup.sh`, chạy tái dựng sạch 100% trên Lab `452263576120`, test `reboot-ec2` sai `InstanceId` (`b10e8609-...`, nhận email `[FAILED]`), chạy `cleanup.sh` đạt `DELETE_COMPLETE` (`sv2-w3-02` → `sv2-w3-05`, `5ca7f52`) |
| **4** | SV2 (`24110327`) | Cost/Cleanup Lab 2, phân tích MTTD/MTTR, Báo cáo cuối kỳ & Worklogs | No AI used | Không sử dụng AI trong Tuần 4 | Tự kiểm tra Cost Explorer (`$0.04`), xác nhận `0` tài nguyên trên CloudShell Lab `452263576120`, tự đối chiếu số liệu thật và hoàn thiện Báo cáo cuối kỳ, Worklog & `README.md` |
| **4** | SV1 (`24110021`) | Xử lý hiển thị AWS Cost Explorer (`-$0.00` → `$1.42`) | ChatGPT | Hỏi lý do Cost Explorer hiển thị `-$0.00` dù thanh budget Learner Lab báo `~$1.4` và cách lọc `Charge type: Usage` | Tự thao tác bật bộ lọc `More filters` → `Charge type` → `Usage` trên AWS Console Lab `381492048733`, đối chiếu khớp tổng `$1.42` và chụp toàn màn hình 2 ảnh minh chứng (`sv1-w4-cost-by-service.png`, `sv1-w4-cost-by-tag.png`) |

---

## 2. Bảng đóng góp thành viên (Team Contribution – 4 tuần)

| Thành viên | Trách nhiệm chính xuyên suốt 4 tuần | Tuần 1 | Tuần 2 | Tuần 3 | Tuần 4 | Tổng giờ (≥ 32.0h) | Chữ ký |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **SV1:** Nguyễn Hữu Huynh (`24110021`) | Khởi tạo repo & `.gitignore`; EC2, SG, CloudWatch Agent & Logs; Runbooks `restart-service` & `clean-disk`; CloudFormation Stack 1 (`01-compute-security-storage.yaml`), Security Hardening 5 lớp & `docs/security-hardening.md`; tích hợp E2E trên Lab `381492048733`, edge-case `simulate-nginx-config-error.sh`; Cost & Cleanup Lab chính; Chương 3, 4, 6, 7 Báo cáo & Demo live AWS | 9.0 | 10.0 | 10.0 | 9.5 | **38.5** | _______________ |
| **SV2:** Lê Thị Hồng Thảo (`24110327`) | Thiết kế luồng điều phối, `service-justification.md`, Sơ đồ kiến trúc v1 & v2 (`architecture.drawio`/`.png`/`.pdf`); SNS/S3, Runbook `reboot-ec2`, Alarms/EventBridge, 3 `test-scripts/simulate-*.sh`; CloudFormation Stack 2 (`02-monitoring-automation.yaml`, Metric Filter, Dashboard), `deploy.sh`/`cleanup.sh`, tái dựng sạch & edge-case trên Lab `452263576120`; Cost & Cleanup Lab 2; `week4-final-test-analysis.md`, biên tập Báo cáo cuối kỳ (Ch. 1, 2, 5, 8, 9), Video Demo & Worklogs tổng hợp | 9.0 | 9.5 | 9.5 | 9.5 | **37.5** | _______________ |
| **Tổng cộng cả nhóm** | *(Yêu cầu tối thiểu: ≥ 8.0 giờ/SV/tuần, ≥ 32.0 giờ/SV, ≥ 64.0 giờ/nhóm)* | **18.0** | **19.5** | **19.5** | **19.0** | **76.0** | |

---

*Chúng tôi cam đoan dự án này là sản phẩm do chính nhóm thực hiện và triển khai thực tế trên tài khoản AWS Academy Learner Lab của nhóm; mọi hỗ trợ từ công cụ AI và tài liệu tham khảo đều đã được khai báo đầy đủ ở trên. Cả hai thành viên đều hiểu và có thể giải thích toàn bộ hệ thống trong buổi kiểm tra vấn đáp (Authorship Check).*
