# Automated Incident Remediation with CloudWatch Alarm & SSM Automation

> **Môn học:** Cloud Computing (Đợt 2 – HK1 2026–2027)  
> **Nhóm lĩnh vực:** Monitoring & Operations  
> **Giảng viên hướng dẫn:** Huỳnh Xuân Phụng  
> **Thành viên nhóm:**
> - **SV1:** `Nguyễn Hữu Huynh` – `24110021`
> - **SV2:** `Lê Thị Hồng Thảo` – `24110327`

---

## Giới thiệu đề tài

Xây dựng cơ chế **tự phục hồi (self-healing)** trên AWS: khi máy chủ EC2 xảy ra sự cố, hệ thống tự động phát hiện qua **CloudWatch Alarm**, kích hoạt **EventBridge** để chạy **SSM Automation Runbook** xử lý sự cố và gửi thông báo kết quả qua **Amazon SNS**.

### 3 kịch bản tự động khắc phục

|  | Sự cố (Incident) | Điều kiện phát hiện (CloudWatch Alarm) | Hành động xử lý (SSM Runbook) | Thông báo |
| :-: | :--- | :--- | :--- | :--- |
| 1 | **Web bị sập** (`nginx` dừng) | Dịch vụ `nginx` không còn hoạt động | Tự động khởi động lại `nginx` (`restart-service`) | Gửi email qua SNS |
| 2 | **Ổ cứng sắp đầy** | Dung lượng đĩa `> 80%` | Tự động dọn file rác / log cũ (`clean-disk`) | Gửi email qua SNS |
| 3 | **CPU quá tải** | `CPU > 80%` liên tục | Tự động reboot máy chủ EC2 (`reboot-ec2`) | Gửi email qua SNS |

## Hạ tầng & Quy định chung

- **Dịch vụ sử dụng:** VPC, EC2, Security Group, CloudWatch (Alarm, Logs, Agent), EventBridge, Systems Manager (Automation), SNS, S3.
- **Tuân thủ AWS Learner Lab:**
  - **Region:** `us-east-1` (hoặc `us-west-2`)
  - **IAM:** Dùng sẵn `LabRole` / `LabInstanceProfile`, không tạo mới IAM User/Role
  - **Compute & Storage:** EC2 `nano`–`large`, EBS `gp2`/`gp3` ≤ 100 GB
  - **Quản lý chi phí:** Gắn đầy đủ tag `Project`, `Owner` cho mọi tài nguyên; stop/terminate tài nguyên sau mỗi buổi thực hành

---

## Cấu trúc thư mục

```text
aws-auto-incident-remediation/
├── .gitignore          # Chặn đẩy file key (.pem, .ppk), credentials, .env lên Git
├── README.md           # Giới thiệu đồ án, thành viên và cấu trúc thư mục
│
├── infra/              # Code dựng hạ tầng (CloudFormation / Terraform / AWS CLI scripts)
│                       # (VPC, EC2, SG, CloudWatch Alarm, EventBridge, SNS...)
│
├── runbooks/           # 3+ SSM Automation runbooks & cấu hình CloudWatch Agent
│                       # (restart-service, clean-disk, reboot-ec2)
│
├── test-scripts/       # Script giả lập 3 sự cố (stress CPU, fill disk, stop service)
│
├── evidence/           # Ảnh chụp màn hình / CLI output (giữ nguyên Account ID, Region, giờ)
│   ├── week1/          # Minh chứng Tuần 1
│   ├── week2/          # Minh chứng Tuần 2
│   ├── week3/          # Minh chứng Tuần 3
│   ├── week4/          # Minh chứng Tuần 4
│   └── cost-cleanup/   # Ảnh Cost Explorer + bằng chứng đã xóa/dừng tài nguyên
│
└── docs/               # Tài liệu nộp bài
    ├── diagram/        # Sơ đồ kiến trúc (draw.io, PNG/PDF)
    ├── worklogs/       # Worklog 4 tuần
    └── report/         # Báo cáo cuối kỳ
```
