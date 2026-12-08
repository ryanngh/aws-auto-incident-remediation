# Ghi chú SSM Agent, CloudWatch Agent & CloudWatch Logs

- **Sinh viên thực hiện:** Nguyễn Hữu Huynh – `24110021` (SV1)
- **Thời điểm:** Tuần 1 (chuẩn bị cho triển khai Tuần 2)

---

## 1. SSM Agent (`amazon-ssm-agent`)

### Vai trò trong hệ thống

- Cho phép mở terminal trực tiếp trên trình duyệt qua **Session Manager** để thao tác với EC2.
- Nhận và chạy lệnh từ xa qua **Run Command (`AWS-RunShellScript`)** cho 2 runbook xử lý sự cố mức hệ điều hành: `restart-service` (khởi động lại `nginx`) và `clean-disk` (dọn `/tmp` và log cũ).
- Nhờ SSM Agent chủ động kết nối ra ngoài qua **Outbound HTTPS (port 443)** tới Public SSM API, nhóm **không cần mở cổng SSH 22**, **không cần mở Inbound 443** và **không cần tạo file khóa `.pem`**.

### 3 điều kiện để EC2 hiện `Online` trong Fleet Manager

1. Máy ảo đang chạy dịch vụ `amazon-ssm-agent` (đã cài sẵn trên Amazon Linux 2023).
2. EC2 được gắn IAM Instance Profile là **`LabInstanceProfile`**.
3. EC2 có đường ra Internet qua cổng **HTTPS 443** (có Public IPv4, Route Table `0.0.0.0/0 → IGW` và Security Group cho phép Outbound HTTPS 443).

### Ghi log thực thi sang Amazon S3

- Khi Run Command chạy xong, SSM Agent đẩy `stdout/stderr` lên S3 Output Bucket (`Execution Output / Audit Logs`) bằng quyền `s3:PutObject` từ `LabInstanceProfile`.

### Kết quả kiểm tra thực tế ở Tuần 1

- Đã kiểm tra trên EC2 `t3.micro` (Amazon Linux 2023) với Security Group chỉ mở Outbound HTTPS 443: dịch vụ `amazon-ssm-agent` chạy ở trạng thái `active (running)`, Fleet Manager hiện `Online`, kết nối Session Manager và chạy `dnf install -y nginx` thành công bình thường.

---

## 2. CloudWatch Agent (`amazon-cloudwatch-agent`) & CloudWatch Logs

### Vì sao phải cài thêm CloudWatch Agent

- CloudWatch mặc định chỉ đọc các chỉ số ở bên ngoài máy ảo (như `CPUUtilization` dùng cho Lỗi 3), không nhìn thấy được dung lượng ổ đĩa trống hay tiến trình đang chạy bên trong hệ điều hành.

### Cấu hình metric dự kiến cho Tuần 2 (namespace `CWAgent`)

- **Plugin `disk`:** Đo `disk_used_percent` của phân vùng `/` để phát hiện **Lỗi 2 — Full Disk** (`disk_used_percent > 80%`).
- **Plugin `procstat`:** Đếm số tiến trình `nginx` đang chạy qua `procstat_lookup_pid_count` để phát hiện **Lỗi 1 — Dead Service** (`procstat_lookup_pid_count < 1`).

### CloudWatch Logs

- Cấu hình CloudWatch Agent đẩy log của `nginx` (`/var/log/nginx/access.log`, `/var/log/nginx/error.log`) và log hệ điều hành lên **CloudWatch Logs** để tiện kiểm tra khi xảy ra sự cố.
