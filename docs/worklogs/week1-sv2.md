# Weekly Worklog - Tuần 1

- **Week:** 1 (from 05/12/2026 to 09/12/2026)
- **Student:** Lê Thị Hồng Thảo - 24110327 (SV2)
- **Project:** Automated Incident Remediation with CloudWatch Alarm & SSM Automation
- **AWS Learner Lab Account:** `452263576120` (Region: `us-east-1`)

| Date | Task performed | Hours | AWS services / resources | Evidence (link / file) | Problems & how solved |
| :--- | :--- | :---: | :--- | :--- | :--- |
| 06/12/2026 | Họp nhóm cùng Hữu Huynh chốt 3 kịch bản sự cố, tên Runbook (`restart-service`, `clean-disk`, `reboot-ec2`), tên SNS Topic (`remediation-alerts`) và rà soát sơ đồ kiến trúc (CloudWatch, EventBridge, SSM, S3, SNS) | 2.5 | CloudWatch, EventBridge, SSM, S3, SNS | `docs/diagram/architecture.png`, `docs/diagram/architecture.drawio` | Thống nhất bộ Tag `Project=aws-auto-incident-remediation` và `Owner=24110327-LeThiHongThao` cho toàn bộ tài nguyên |
| 08/12/2026 | Tìm hiểu luồng CloudWatch Alarm -> EventBridge -> SSM Automation -> S3 / SNS và cấu trúc mẫu Runbook YAML (`schemaVersion: '0.3'`) | 1.5 | CloudWatch, EventBridge, SSM, S3, SNS | `docs/automation-flow-notes.md` | Phân biệt rõ khi nào dùng `aws:runCommand` (`restart-service`, `clean-disk`) và khi nào dùng `aws:executeAwsApi` (`reboot-ec2`, `sns:Publish`) |
| 09/12/2026 | Viết tài liệu giải thích lý do chọn 7 dịch vụ AWS trên sơ đồ đối chiếu với giới hạn của AWS Learner Lab | 1.0 | EC2, VPC, CloudWatch, EventBridge, SSM, S3, SNS | `docs/service-justification.md` | Tổng hợp rõ lý do chọn Default VPC (Public Subnet + IGW) để tránh tốn phí NAT Gateway / VPC Endpoints và dùng S3 lưu log Run Command |
| 09/12/2026 | Kiểm tra quyền `LabRole` / `LabInstanceProfile` trên IAM; tạo SNS Standard Topic `remediation-alerts` + xác nhận email & test gửi mail cho cả 2 thành viên; tạo S3 Bucket `auto-remediation-logs-452263576120-us-east-1` (Block all public access, SSE-S3); kiểm tra Tag tài nguyên trên Lab SV2 | 2.5 | IAM (`LabRole`), SNS (`remediation-alerts`), S3 (`auto-remediation-logs-452263576120-us-east-1`), CloudShell (`resourcegroupstaggingapi`) | `evidence/week1/sv2-01-iam-labrole.png` đến `sv2-06-tag-editor.png` | Mở Resource Explorer bị chặn quyền (`resource-explorer-2:Search`) của Learner Lab nên chuyển sang chạy lệnh `aws resourcegroupstaggingapi get-resources --no-cli-pager` trên CloudShell để kiểm tra đủ cả SNS và S3 |
| 09/12/2026 | Kiểm tra lại toàn bộ 6 ảnh minh chứng (Account ID, Region `us-east-1`, ngày giờ), soát chéo với phần của SV1 và hoàn thiện Worklog Tuần 1 | 1.5 | AWS Console, GitHub | `docs/worklogs/week1-sv2.md` | Kiểm tra đầy đủ 2 hộp thư đều nhận được mail test từ SNS và bảng CloudShell hiện đủ 2 Tag cho cả SNS Topic lẫn S3 Bucket |
| **Total** | | **9.0** | *(Yêu cầu >= 8.0 giờ)* | | |
