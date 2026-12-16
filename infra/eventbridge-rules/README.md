# Cấu hình 3 EventBridge Rules (CloudWatch Alarm → SSM Automation)

Thư mục này chứa 3 **Event Pattern JSON** chuẩn (dùng trực tiếp cho `aws events put-rule --event-pattern file://...` hoặc dán thẳng vào AWS Console) và tham số **Target Input** để SV1 cấu hình trên Account E2E (`381492048733`, Region `us-east-1`).

---

## 1. Bảng ánh xạ 3 EventBridge Rules

| Tên Rule | File Event Pattern | Alarm kích hoạt | SSM Automation Runbook Target |
| :--- | :--- | :--- | :--- |
| `rule-alarm-nginx-down` | `rule-alarm-nginx-down.json` | `alarm-nginx-down` | `restart-service` (`$DEFAULT`) |
| `rule-alarm-high-disk` | `rule-alarm-high-disk.json` | `alarm-high-disk` | `clean-disk` (`$DEFAULT`) |
| `rule-alarm-high-cpu` | `rule-alarm-high-cpu.json` | `alarm-high-cpu` | `reboot-ec2` (`$DEFAULT`) |

---

## 2. Cấu hình chung bắt buộc (AWS Learner Lab)

- **Event bus:** `default`
- **Target type:** `AWS service` → **`Systems Manager Automation`**
- **Target ARN format:** `arn:aws:ssm:us-east-1:381492048733:automation-definition/<runbook-name>:$DEFAULT`
- **Execution role:** Chọn **Use existing role → `LabRole`** (`arn:aws:iam::381492048733:role/LabRole`).  
  *(Tuyệt đối **không** chọn "Create a new role for this specific resource" vì Learner Lab chặn quyền tạo IAM Role.)*
- **Tags:** `Project=aws-auto-incident-remediation`, `Owner=24110021-NguyenHuuHuynh`

---

## 3. Tham số Target Input (Constant JSON)

> **Lưu ý quan trọng:** SSM Automation API yêu cầu **mọi giá trị tham số truyền từ EventBridge phải đặt trong mảng chuỗi `["..."]`** (nếu để chuỗi đơn `"..."` sẽ lỗi ngầm khi kích hoạt).  
> Thay `<INSTANCE_ID>` bằng ID EC2 thực tế (ví dụ `i-0a8e732afe61d4cd8`).

### 3.1. Cho `rule-alarm-nginx-down` (`restart-service`) và `rule-alarm-high-disk` (`clean-disk`)

```json
{
  "InstanceId": ["<INSTANCE_ID>"],
  "AutomationAssumeRole": ["arn:aws:iam::381492048733:role/LabRole"],
  "SNSTopicArn": ["arn:aws:sns:us-east-1:381492048733:remediation-alerts"],
  "OutputS3BucketName": ["auto-remediation-logs-381492048733-us-east-1"]
}
```

### 3.2. Cho `rule-alarm-high-cpu` (`reboot-ec2`)

*(Runbook `reboot-ec2` dùng `aws:executeAwsApi`, không dùng Run Command nên **không** truyền `OutputS3BucketName`.)*

```json
{
  "InstanceId": ["<INSTANCE_ID>"],
  "AutomationAssumeRole": ["arn:aws:iam::381492048733:role/LabRole"],
  "SNSTopicArn": ["arn:aws:sns:us-east-1:381492048733:remediation-alerts"]
}
```
