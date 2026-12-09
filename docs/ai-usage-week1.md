# Nhật ký sử dụng AI (AI Usage Declaration) - Tuần 1

- **Đề tài:** Automated Incident Remediation with CloudWatch Alarm & SSM Automation
- **Sinh viên thực hiện:**
  - **SV1:** Nguyễn Hữu Huynh (`24110021`)
  - **SV2:** Lê Thị Hồng Thảo (`24110327`)

---

## Phần 1: Sinh viên 1 - Nguyễn Hữu Huynh (`24110021`)

### 1.1. Cấu hình `.gitignore` chặn lộ thông tin nhạy cảm trên AWS Learner Lab

**AI TOOL:** Google Gemini 4 Hydrogen (Medium)

**PROMPT**

> tôi đang thực hiện project cuối kì về Automated Incident Remediation with CloudWatch Alarm & SSM Automation trong file rubric có đoạn
>
> | **Secrets** | Never commit AWS credentials, labsuser.pem/.ppk, passwords or API keys to Git or to the report. |
> | :---------- | :---------------------------------------------------------------------------------------------- |
>
> bạn hãy cho tôi lưu ý gitignore cần ghi những gì

**AI TẠO RA**

Với project cuối kỳ Automated Incident Remediation with CloudWatch Alarm & SSM Automation, phần `.gitignore` nên tập trung bảo vệ các thông tin nhạy cảm của AWS Learner Lab, đồng thời tránh đưa các file tạm, log và file sinh ra trong quá trình thực nghiệm lên GitHub.

File `.gitignore` đề xuất:

```gitignore
# AWS credentials & private keys (QUAN TRỌNG - quy định AWS Learner Lab)
*.pem
*.ppk
*.key
.aws/
credentials
config
*credentials*.csv
*accessKeys*.csv

# Environment & secrets
.env
.env.*
*.secret

# Terraform / IaC local state & variables
.terraform/
*.tfstate
*.tfstate.*
*.tfvars

# Python / Node / Scripts cache
__pycache__/
*.pyc
.venv/
node_modules/

# Logs & temporary files
*.log
*.tmp

# OS & Editor junk
.DS_Store
Thumbs.db
desktop.ini
.vscode/
.idea/
*.swp
```

**SV ĐÃ SỬA/KIỂM CHỨNG**

- Đọc hiểu từng nhóm luật trong mẫu AI gợi ý (đặc biệt nhóm file khóa `*.pem`, `*.ppk`, `.aws/`, `*credentials*.csv`, `*accessKeys*.csv` và file state IaC `*.tfstate`).
- Đưa trực tiếp vào file `.gitignore` của repo `aws-auto-incident-remediation` (commit `0cb2b57`), đồng thời chọn phương án dùng SSM Session Manager thay cho SSH 22 nên không tạo file `.pem` trên máy.
- Kiểm tra lại bằng `git status` và `git log --stat` trước mỗi lần push để chắc chắn không có file key, mật khẩu hay file rác nào lọt lên GitHub.

---

### 1.2. Xử lý lỗi SCP chặn Tag Editor khi kiểm tra Tag trên Lab Nguyễn Hữu Huynh

**AI TOOL:** Google Gemini 4 Hydrogen (Medium)

**PROMPT**

> Tại sao trong Tag Editor trên AWS Learner Lab để lọc tag Project=aws-auto-incident-remediation bị báo lỗi explicit deny in a service control policy như ảnh. Có cách nào check được Tags đã tạo không

**AI TẠO RA**

Lỗi trên là do Service Control Policy (SCP) của AWS Learner Lab chặn dịch vụ Resource Explorer mới. Bạn có thể dùng AWS CLI gọi Resource Groups Tagging API ngay trong Session Manager của EC2 để liệt kê các tài nguyên theo tag:

```bash
aws resourcegroupstaggingapi get-resources \
  --region us-east-1 \
  --tag-filters Key=Project,Values=aws-auto-incident-remediation \
  --output table
```

**SV ĐÃ SỬA/KIỂM CHỨNG**

- Tự chạy lệnh trực tiếp trong phiên SSM Session Manager trên máy `auto-remediation-web-test` (`i-092a701ad200b3c2e`, Lab `381492048733`).
- Kiểm tra kết quả trả về khớp đủ 3 tài nguyên đã tạo (Security Group `sg-07831078cd0518529`, EC2 `i-092a701ad200b3c2e`, EBS Volume `vol-02b1af667e1a72ef2`) cùng đủ 3 tag `Project`, `Owner`, `Name`.
- Lưu ảnh minh chứng tại `evidence/week1/sv1-06-tag-editor.png` và ghi nhận lỗi thật này vào `docs/worklogs/week1-sv1.md`.

---

## Phần 2: Sinh viên 2 - Lê Thị Hồng Thảo (`24110327`)

### 2. Tham khảo mẫu SSM Automation Runbook YAML & cách dùng `LabRole`

**AI TOOL:** Google Gemini 4 Hydrogen (Medium)

**PROMPT**

> Nhóm mình đang làm đồ án AWS tự động khắc phục sự cố trên EC2 (dừng nginx, đầy ổ đĩa, CPU cao) trên tài khoản AWS Academy Learner Lab (region us-east-1, chỉ được dùng sẵn LabRole). Bạn gợi ý giúp mình mẫu Runbook YAML của SSM Automation (schemaVersion 0.3) để khởi động lại nginx rồi gửi mail qua SNS, với giải thích ngắn gọn khi nào dùng aws:runCommand và khi nào dùng aws:executeAwsApi nhé.

**AI TẠO RA**

- **`aws:runCommand` (`AWS-RunShellScript`):** dùng khi cần chạy lệnh Linux bên trong hệ điều hành EC2 thông qua SSM Agent (phù hợp cho kịch bản khởi động lại `nginx` và dọn file rác ổ đĩa).
- **`aws:executeAwsApi`:** dùng khi gọi trực tiếp AWS API ở tầng điều khiển bằng `LabRole` (phù hợp cho `ec2:RebootInstances` khi CPU quá tải và `sns:Publish` để gửi thông báo).

Mẫu Runbook YAML gợi ý:

```yaml
schemaVersion: "0.3"
description: "Restart nginx on EC2 and notify via SNS"
assumeRole: "{{ AutomationAssumeRole }}"
parameters:
  InstanceId:
    type: String
  AutomationAssumeRole:
    type: String
  SNSTopicArn:
    type: String
mainSteps:
  - name: RestartNginx
    action: "aws:runCommand"
    inputs:
      DocumentName: "AWS-RunShellScript"
      InstanceIds:
        - "{{ InstanceId }}"
      Parameters:
        commands:
          - "sudo systemctl restart nginx"
          - "sudo systemctl is-active nginx"
  - name: NotifySNS
    action: "aws:executeAwsApi"
    inputs:
      Service: sns
      Api: Publish
      TopicArn: "{{ SNSTopicArn }}"
      Subject: "[Auto-Remediation] Nginx restarted"
      Message: "Nginx on {{ InstanceId }} has been restarted."
```

**SV ĐÃ SỬA/KIỂM CHỨNG**

- Đọc hiểu từng trường trong mẫu YAML, sau đó tự bổ sung thêm tham số `OutputS3BucketName` / `OutputS3KeyPrefix` để xuất log thực thi lên S3 và tách thành 2 nhánh `NotifySuccess` / `NotifyFailure` (`onFailure`) cho khớp sơ đồ `docs/diagram/architecture.png`, lưu trong `docs/automation-flow-notes.md`.
- Tự mở IAM Console trên Lab SV2 (`452263576120`) để kiểm tra thực tế `LabRole` (xác nhận tab `Trust relationships` đã có đủ `ec2.amazonaws.com`, `ssm.amazonaws.com`, `events.amazonaws.com`, `sns.amazonaws.com`, `s3.amazonaws.com`).
- Tự tạo SNS Standard Topic `remediation-alerts`, xác nhận email cho cả 2 thành viên và bấm Publish test nhận được email ở cả 2 hộp thư (`sv2-02` đến `sv2-04`).

---
