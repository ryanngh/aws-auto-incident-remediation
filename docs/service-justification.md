# Giải thích lý do chọn các dịch vụ AWS

- **Sinh viên thực hiện:** Lê Thị Hồng Thảo (`24110327` - SV2)
- **Tuần:** 1
---

## 1. Bảng tóm tắt 7 dịch vụ sử dụng (theo `docs/diagram/architecture.png`)

| Dịch vụ AWS | Dùng để làm gì trong đồ án | Lý do chọn (so với cách khác) | Tuân thủ giới hạn Learner Lab |
| :--- | :--- | :--- | :--- |
| **Amazon EC2** (`t3.micro`, Amazon Linux 2023, EBS `8 GiB gp3`) | Chạy web server `nginx` và làm máy thử nghiệm cho cả 3 kịch bản lỗi | Nhẹ, phổ biến, cài được sẵn SSM Agent và CloudWatch Agent để test thật | Thuộc nhóm `nano` -> `large`, chỉ chạy 1 máy (<= 9 máy), ổ EBS `8 GiB gp3` (<= 100 GB) |
| **Default VPC** (Public Subnet + IGW + Route Table) | Cho EC2 có mạng ra Internet để Agent gọi tới các dịch vụ AWS | Không dùng Private Subnet + NAT Gateway (~$0.045/giờ) hay VPC Endpoints (cũng tốn phí theo giờ); bù lại khóa Security Group chỉ mở Inbound HTTP 80 | Chi phí mạng **$0**, đỡ tốn ngân sách Lab |
| **Amazon CloudWatch** (Metrics, Alarms, CloudWatch Logs) | Nhận chỉ số CPU, ổ đĩa, tiến trình `nginx`, lưu log và bật Alarm khi vượt ngưỡng | Tích hợp sẵn với EC2 và EventBridge, có thêm CloudWatch Logs để xem log khi gặp lỗi | Dùng lượng metric, alarm và log tối thiểu trong Free Tier |
| **Amazon EventBridge** (Default Event Bus + 3 Rules) | Bắt sự kiện Alarm chuyển sang `ALARM` và gọi đúng Runbook | Tách riêng phần cảnh báo và phần xử lý, lọc thẳng theo tên Alarm mà không cần viết thêm hàm Lambda trung gian | Chạy serverless, lưu lượng test nhỏ nên gần như miễn phí |
| **AWS Systems Manager (SSM)** (Session Manager, Run Command, Automation) | Vào shell không cần SSH và chạy 3 Runbook tự sửa lỗi (`restart-service`, `clean-disk`, `reboot-ec2`) | Đáp ứng đúng yêu cầu đề tài, không phải mở cổng SSH 22 hay giữ file `.pem`; dùng được cả 2 kiểu chạy lệnh trong OS và gọi API reboot | Dùng sẵn `LabRole` và `LabInstanceProfile`, không tạo IAM Role mới |
| **Amazon S3** (Execution Output / Audit Logs) | Lưu kết quả `stdout/stderr` của Run Command | Giữ lại log thực thi kể cả khi EC2 bị reboot hoặc xóa sau buổi test, dễ mở lại kiểm tra khi vấn đáp | Bucket rỗng không tốn tiền, lưu vài file log text tốn rất ít (< $0.01) |
| **Amazon SNS** (Topic `remediation-alerts`) | Gửi email khi có Direct Alarm Alert và báo kết quả `onSuccess` / `onFailure` từ Runbook | Dễ cấu hình, gọi trực tiếp từ Runbook qua `sns:Publish` hoặc gắn thẳng vào Alarm | Dùng loại **Standard** (vì FIFO không gửi Email được), miễn phí Free Tier (1.000 email/tháng) |

---

## 2. Giải thích thêm một số lựa chọn thiết kế chính

1. **Vì sao không mở SSH 22 mà dùng Session Manager?**
   - Mở cổng SSH 22 ra `0.0.0.0/0` dễ bị quét mật khẩu/key và phải giữ file `.pem` dễ lỡ tay đẩy lên Git. Dùng SSM Session Manager chỉ cần kết nối **Outbound HTTPS (443)** từ SSM Agent trên EC2 đi ra, không cần mở cổng nào ở chiều vào ngoài HTTP 80 cho web.
2. **Vì sao đặt EC2 ở Public Subnet của Default VPC?**
   - Trên AWS Learner Lab, ngân sách có hạn; nếu dựng Private Subnet kèm NAT Gateway hoặc Interface VPC Endpoints thì sẽ bị trừ tiền theo giờ liên tục ngay cả lúc không test. Đặt ở Public Subnet với `Route Table: 0.0.0.0/0 -> IGW` thì chi phí mạng là `$0`, còn chiều vào đã có Security Group chặn lại.
3. **Vì sao dùng thêm CloudWatch Agent và S3 Output?**
   - CloudWatch mặc định chỉ thấy chỉ số bên ngoài máy ảo (như CPU), không thấy dung lượng ổ đĩa hay tiến trình `nginx` bên trong nên cần CloudWatch Agent (`disk`, `procstat`) và CloudWatch Logs.
   - Còn S3 Output dùng để lưu lại output của Run Command (`s3:PutObject` từ `LabInstanceProfile`) giúp nhóm có bằng chứng rõ ràng về thời điểm chạy và kết quả sửa lỗi.
