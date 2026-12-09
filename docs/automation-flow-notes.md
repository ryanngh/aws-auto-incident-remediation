# Ghi chú luồng CloudWatch Alarm → EventBridge → SSM Automation & SNS

- **Sinh viên thực hiện:** Lê Thị Hồng Thảo – `24110327` (SV2)
- **Thời điểm:** Tuần 1 (chuẩn bị cho triển khai Tuần 2)

---

## 1. Tổng quan luồng tự động khắc phục sự cố (theo `docs/diagram/architecture.png`)

Toàn bộ luồng tự phục hồi (self-healing) khi có sự cố trên EC2 (`t3.micro`, region `us-east-1`) diễn ra theo các bước trong sơ đồ kiến trúc:

1. **Bước 1 — Thu thập metric & phát hiện ngưỡng lỗi (CloudWatch):**
   - EC2 native đẩy metric `CPUUtilization` lên **Amazon CloudWatch**.
   - **CloudWatch Agent** cài trên EC2 đẩy metric hệ điều hành lên namespace `CWAgent`: `procstat_lookup_pid_count` (`procstat`) và `disk_used_percent` (`disk`), đồng thời đẩy log `nginx` & OS về **CloudWatch Logs**.
   - 3 **CloudWatch Alarms** theo dõi 3 kịch bản:
     - **Dead Service:** `procstat_lookup_pid_count < 1` (`nginx` dừng)
     - **Full Disk:** `disk_used_percent > 80%`
     - **High CPU:** `CPUUtilization > 80%`
2. **Bước 2a — Kích hoạt định tuyến sự kiện (EventBridge):**
   - Khi Alarm chuyển sang trạng thái `ALARM`, CloudWatch tự động phát sự kiện `CloudWatch Alarm State Change` lên **EventBridge Default Event Bus**.
   - **3 Event Rules** lọc theo tên Alarm (`detail.alarmName`) để ánh xạ chính xác từng sự cố sang đúng Runbook (`restart-service`, `clean-disk`, `reboot-ec2`).
3. **Bước 2b — Cảnh báo trực tiếp phòng hờ (Direct Alarm Alert):**
   - Song song với EventBridge, CloudWatch Alarm cũng có thể gửi cảnh báo tức thì tới **SNS Topic `remediation-alerts`** để Admin nắm được sự cố ngay cả khi quy trình automation gặp trục trặc.
4. **Bước 3 — Khởi chạy Runbook (`StartAutomationExecution`):**
   - EventBridge Rule gọi target **AWS Systems Manager Automation**, truyền vào `InstanceId` của EC2 gặp sự cố và dùng quyền từ **`LabRole`** (`AutomationAssumeRole` + `PassRole`).
5. **Bước 4a & 4b — Thực thi hành động khắc phục (2 cơ chế):**
   - **4a (OS-Level Shell Runbooks — `restart-service`, `clean-disk`):** SSM Automation gọi **SSM Run Command (`AWS-RunShellScript`)** gửi lệnh qua kết nối Outbound HTTPS 443 xuống **SSM Agent** trên EC2 để khởi động lại `nginx` hoặc dọn `/tmp` & log cũ.
   - **4b (EC2 Control Plane API — `reboot-ec2`):** SSM Automation dùng `aws:executeAwsApi` gọi thẳng API `ec2:RebootInstances` ở tầng điều khiển của AWS, **bỏ qua OS/SSM Agent** (tránh trường hợp CPU 100% làm OS bị treo không nhận được shell command).
6. **Bước 5 — Lưu vết log thực thi (S3 Output Bucket):**
   - Với các Runbook chạy qua Run Command, SSM Agent đẩy `stdout/stderr` lên **Amazon S3 (`Execution Output / Audit Logs`)** thông qua quyền `s3:PutObject` của `LabInstanceProfile`.
7. **Bước 6 & 7 — Gửi thông báo kết quả qua Email (Amazon SNS):**
   - Bước cuối của mỗi Runbook gọi `sns:Publish` (`onSuccess` / `onFailure`) tới **SNS Topic `remediation-alerts`**.
   - Amazon SNS gửi email thông báo kết quả xử lý (kèm trạng thái dịch vụ/dung lượng đĩa hoặc xác nhận reboot) về hộp thư của **SV1 & SV2**.

---

## 2. Cách CloudWatch Alarm kích hoạt EventBridge (3 Event Rules)

### Cơ chế Event Pattern trên Default Event Bus

CloudWatch tích hợp sẵn với **Default Event Bus** của EventBridge: mỗi lần Alarm đổi trạng thái (`OK → ALARM`, `ALARM → OK`,...), CloudWatch tự bắn một JSON event có `source = "aws.cloudwatch"` và `detail-type = "CloudWatch Alarm State Change"`.

Mẫu **Event Pattern** dùng để cấu hình EventBridge Rule (chỉ kích hoạt khi trạng thái chuyển sang `ALARM`):

```json
{
  "source": ["aws.cloudwatch"],
  "detail-type": ["CloudWatch Alarm State Change"],
  "detail": {
    "alarmName": ["alarm-nginx-down"],
    "state": {
      "value": ["ALARM"]
    }
  }
}
```

### Bảng ánh xạ 3 Event Rules & lưu ý đánh giá cho Tuần 2

| Kịch bản sự cố                     | Tên Alarm dự kiến  | Điều kiện kích hoạt                        | Runbook Target    | Cơ chế thực thi chính                       |
| :--------------------------------- | :----------------- | :----------------------------------------- | :---------------- | :------------------------------------------ |
| **1. Dead Service** (`nginx` dừng) | `alarm-nginx-down` | `procstat_lookup_pid_count < 1` (1/1 phút) | `restart-service` | `aws:runCommand` (`AWS-RunShellScript`)     |
| **2. Full Disk** (ổ cứng đầy)      | `alarm-high-disk`  | `disk_used_percent > 80%` (1/1 phút)       | `clean-disk`      | `aws:runCommand` (`AWS-RunShellScript`)     |
| **3. High CPU** (CPU quá tải)      | `alarm-high-cpu`   | `CPUUtilization > 80%` (2/2 phút)          | `reboot-ec2`      | `aws:executeAwsApi` (`ec2:RebootInstances`) |

### Lưu ý quan trọng khi cấu hình Alarm ở Tuần 2

- **Với Dead Service (`procstat_lookup_pid_count`):** Cần kiểm tra thuộc tính `TreatMissingData` (nếu khi `nginx` tắt mà `procstat` không gửi điểm dữ liệu hoặc trả về `0`, tránh để trạng thái `INSUFFICIENT_DATA` làm Alarm không chuyển sang `ALARM`).
- **Với High CPU (`CPUUtilization`):** Nên để `Evaluation periods = 2 out of 2` (2 phút liên tiếp > 80%) để tránh reboot nhầm EC2 khi có tải tăng đột biến ngắn hạn.
- **EventBridge Target Role:** Chọn **Use existing role → `LabRole`** (không tạo role mới theo quy định Learner Lab).

---

## 3. Cấu trúc mẫu SSM Automation Runbook YAML (`schemaVersion: '0.3'`)

### Phân biệt 2 Action chính sử dụng trong đồ án

1. **`aws:runCommand` (gọi Document `AWS-RunShellScript`):**
   - Thực thi kịch bản bash bên trong hệ điều hành Linux thông qua SSM Agent.
   - Dùng cho **`restart-service`** (`sudo systemctl restart nginx` + kiểm tra `is-active`) và **`clean-disk`** (xóa file rác/log cũ + kiểm tra lại `df -h`).
   - Hỗ trợ tham số `OutputS3BucketName` / `OutputS3KeyPrefix` để tự động lưu log `stdout/stderr` lên S3.
2. **`aws:executeAwsApi`:**
   - Gọi trực tiếp AWS Service API ở tầng điều khiển (Control Plane) thông qua `LabRole`.
   - Dùng cho **`reboot-ec2`** (gọi `ec2:RebootInstances`) và bước thông báo kết quả ở cuối cả 3 Runbook (gọi `sns:Publish` cho cả nhánh `onSuccess` và `onFailure`).

### Mẫu YAML Runbook tham khảo (`restart-service` kèm xử lý `onSuccess / onFailure`)

```yaml
schemaVersion: "0.3"
description: "Auto-remediate dead nginx service via SSM Run Command and notify result via SNS"
assumeRole: "{{ AutomationAssumeRole }}"
parameters:
  InstanceId:
    type: String
    description: "ID cua EC2 instance gap su co"
  AutomationAssumeRole:
    type: String
    description: "ARN cua LabRole de SSM Automation assume"
  SNSTopicArn:
    type: String
    description: "ARN cua SNS Topic remediation-alerts"
  OutputS3BucketName:
    type: String
    default: ""
    description: "Ten S3 bucket luu execution stdout/stderr (tuy chon)"

mainSteps:
  - name: RestartNginx
    action: "aws:runCommand"
    onFailure: "step:NotifyFailure"
    inputs:
      DocumentName: "AWS-RunShellScript"
      InstanceIds:
        - "{{ InstanceId }}"
      OutputS3BucketName: "{{ OutputS3BucketName }}"
      OutputS3KeyPrefix: "ssm-logs/restart-service"
      Parameters:
        commands:
          - "sudo systemctl restart nginx"
          - "sudo systemctl is-active nginx"

  - name: NotifySuccess
    action: "aws:executeAwsApi"
    isEnd: true
    inputs:
      Service: sns
      Api: Publish
      TopicArn: "{{ SNSTopicArn }}"
      Subject: "[Auto-Remediation][SUCCESS] Nginx restarted on {{ InstanceId }}"
      Message: "Dich vu nginx tren EC2 {{ InstanceId }} da duoc khoi dong lai tu dong va dang hoat dong binh thuong."

  - name: NotifyFailure
    action: "aws:executeAwsApi"
    isEnd: true
    inputs:
      Service: sns
      Api: Publish
      TopicArn: "{{ SNSTopicArn }}"
      Subject: "[Auto-Remediation][FAILED] Nginx restart failed on {{ InstanceId }}"
      Message: "Khoi dong lai nginx tren EC2 {{ InstanceId }} that bai. Vui long kiem tra log trong S3 hoac SSM Automation."
```

### Đoạn gọi Control Plane API cho Runbook `reboot-ec2`

Thay vì dùng `aws:runCommand`, bước xử lý chính của `reboot-ec2` gọi thẳng EC2 API để đảm bảo hoạt động ngay cả khi OS bị nghẽn CPU:

```yaml
- name: RebootEC2Instance
  action: "aws:executeAwsApi"
  onFailure: "step:NotifyFailure"
  inputs:
    Service: ec2
    Api: RebootInstances
    InstanceIds:
      - "{{ InstanceId }}"
```

---

## 4. Amazon SNS (`remediation-alerts`) & Lưu ý cấu hình

- **Loại Topic bắt buộc — `Standard`:** Không chọn `FIFO` vì SNS FIFO chỉ hỗ trợ giao thức SQS/Lambda nhất định và **không hỗ trợ giao thức Email**.
- **Tên Topic thống nhất theo sơ đồ:** `remediation-alerts` (Region: `us-east-1`).
- **Subscriptions:** Thêm email của **cả SV1 và SV2** với protocol `Email`; cả hai phải mở hộp thư (kiểm tra cả Spam) và bấm **Confirm subscription** để trạng thái chuyển sang `Confirmed`.
- **Quản lý Tag & Chi phí:**
  - Gắn đầy đủ Tag: `Project=aws-auto-incident-remediation`, `Owner=24110327-LeThiHongThao`, `Environment=dev`.
  - SNS nằm trong AWS Free Tier (1.000 email/tháng miễn phí) và không tốn phí khi ở trạng thái chờ, nên giữ lại Topic sau Tuần 1 để dùng tiếp cho Tuần 2.

---

## 5. Kiểm tra quyền `LabRole` trên IAM (Tuân thủ giới hạn AWS Learner Lab)

Theo quy định Learner Lab, nhóm **không được phép tạo IAM User, Group hoặc Role mới**. Toàn bộ phần điều phối sẽ sử dụng lại **`LabRole`** có sẵn:

- **EventBridge Rule:** Dùng `LabRole` (quyền `ssm:StartAutomationExecution` và `iam:PassRole`) để kích hoạt SSM Automation.
- **SSM Automation (`AutomationAssumeRole`):** Assume `LabRole` để gọi `ssm:SendCommand` (Run Command), `ec2:RebootInstances` (Control Plane API) và `sns:Publish` (gửi email thông báo).

### Kết quả kiểm tra thực tế trên IAM Consol

- **ARN của `LabRole`:** `arn:aws:iam::452263576120:role/LabRole`
- **Trust relationships (`sts:AssumeRole`):** Đã kiểm tra có đầy đủ các service cần dùng cho đồ án:
  - `ec2.amazonaws.com`
  - `ssm.amazonaws.com`
  - `events.amazonaws.com`
  - `sns.amazonaws.com`, `logs.amazonaws.com`, `s3.amazonaws.com`
  - Cho phép chính `arn:aws:iam::452263576120:role/LabRole` thực hiện `sts:AssumeRole`.
