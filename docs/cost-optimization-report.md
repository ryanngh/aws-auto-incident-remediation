# Báo cáo Quản lý Chi phí, Tối ưu & Dọn dẹp Tài nguyên (Cost Optimization & Cleanup Report)

- **Người thực hiện:** Nguyễn Hữu Huynh – `24110021` (SV1) *(phối hợp tổng hợp dữ liệu Lab 2 cùng Lê Thị Hồng Thảo – `24110327`, SV2)*
- **Đề tài:** Automated Incident Remediation with CloudWatch Alarm & SSM Automation *(Monitoring & Operations)*
- **Region triển khai:** `us-east-1`
- **Ngày kiểm chứng cuối kỳ:** `31/12/2026` (Lab SV1 `381492048733`) & `29/12/2026` (Lab SV2 `452263576120`)

---

## 1. Tổng hợp chi phí thực tế từ AWS Cost Explorer (cả 2 Learner Lab)

| Tài khoản AWS Learner Lab | Vai trò môi trường | Bộ lọc Cost Explorer | Khoảng thời gian | Tổng chi phí | Chi phí TB/ngày | Số service phát sinh | Bằng chứng |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :--- |
| **Lab SV1 (`381492048733`)** | Tích hợp E2E chính, Security Hardening & Dashboard live (Tuần 1–4) | `Daily`, `Group by: Service`, lọc **`Charge type: Usage`** *(loại `Credit` âm từ Learner Lab)* | `Nov-01` → `Dec-31` (`2026`) *(tháng 11: `$0.00`)* | **`$1.42`** | **`$0.02`** | `14` | [sv1-w4-cost-by-service.png](../evidence/week4/sv1-w4-cost-by-service.png) |
| **Lab SV2 (`452263576120`)** | Unit-test độc lập, tái dựng IaC & kiểm thử nhánh lỗi `reboot-ec2` | `Daily`, `Group by: Service` | `2026-12-01` → `2026-12-29` | **`$0.04`** | **`$0.00`** | `14` | [sv2-w4-cost-lab2.png](../evidence/cost-cleanup/sv2-w4-cost-lab2.png) |
| **Tổng cộng cả nhóm (2 Lab)** | Toàn bộ vòng đời 4 tuần đồ án | — | Tháng `12/2026` | **`$1.46`** | — | — | Chưa tới `1.5%` ngân sách mỗi Lab |

> **Ghi chú về cách đọc Cost Explorer trên AWS Academy Learner Lab:** Trên Lab SV1 (`381492048733`), nếu không lọc `Charge type`, khoản **Credit** âm từ ngân sách Lab sẽ cộng gộp với chi phí **Usage** dương khiến ô `Total cost` hiển thị `-$0.00`. Nhóm đã bật bộ lọc **`Charge type: Usage`** (`More filters → Charge type → Usage`) để phản ánh trung thực toàn bộ chi phí sử dụng thực tế là **`$1.42`**.

### Phân tích xu hướng chi phí thực tế

- **Lab SV1 (`381492048733`):**
  - **Tháng `11/2026` (`Nov-01` → `Nov-30`):** `$0.00` (chưa triển khai tài nguyên).
  - **Giai đoạn Tuần 1–2 (`Dec-08`, `Dec-15` → `Dec-16`):** chi phí ban đầu khoảng **`~$0.01`–`$0.10/ngày`** khi dựng và kiểm thử thủ công (`EC2-Instances`, `EC2-Other`, `VPC`, `CloudWatch`, `Systems Manager`, `S3`, `Key Management Service`).
  - **Giai đoạn giữa Tuần 2–3 (`Dec-17` → `Dec-22`):** duy trì ở mức thấp **`~$0.03/ngày`** (chủ yếu là `EC2-Other` / EBS và `CloudWatch`).
  - **Giai đoạn IaC & Tuần 4 (`Dec-23` → `Dec-31`):** đạt đỉnh **`~$0.15/ngày`** vào ngày `Dec-23` khi triển khai đồng thời 2 CloudFormation Stacks & Dashboard. Từ `Dec-24` đến `Dec-30`, dù đã **Stop EC2 (`i-0ed5503d4f89fa746`)** đưa chi phí `EC2-Instances` về `$0`, hệ thống vẫn phát sinh đều **`~$0.13/ngày`**, chủ yếu từ **`CloudWatch` (~`$0.11/ngày`)** *(custom metrics `CWAgent`, 3 Alarms, Dashboard 7 widgets)* và **`EC2-Other` (~`$0.02/ngày`)** *(ổ đĩa EBS `8 GiB gp3`)*.
  - *Lưu ý minh bạch số liệu:* Ảnh Cost Explorer tổng thể trên Lab SV1 ghi nhận phần biểu đồ cột và tổng `$1.42` theo từng ngày (`Charge type: Usage`); nhóm không suy diễn số tiền lẻ theo từng service vượt quá dữ liệu hiển thị trực quan trên biểu đồ.
- **Lab SV2 (`452263576120`):**
  - Phát sinh tập trung đúng 2 ngày kiểm thử: `Dec-16` (`$0.01`) và `Dec-23` (`$0.03`, gồm `Systems Manager` `$0.02` và `EC2-Instances` `$0.01`).
  - Từ `Dec-24` đến `Dec-29` duy trì **`$0.00/ngày`** nhờ đã chạy `./infra/cleanup.sh` xóa sạch cả 2 Stack ngay sau buổi kiểm thử.

> **Bài học vận hành quan trọng:** Chỉ **Stop EC2** chưa đủ đưa chi phí về `$0` (bằng chứng thực tế từ `Dec-24`–`Dec-30` trên Lab SV1 vẫn tốn `~$0.13/ngày` cho `CloudWatch` và `EBS`). Muốn chi phí duy trì về **`$0.00/ngày`** (như Lab SV2 từ `Dec-24`–`Dec-29`), cần chạy `./infra/cleanup.sh` xóa sạch cả 2 CloudFormation Stacks sau khi hoàn tất phiên kiểm thử.

---

## 2. Chiến lược gắn Tag & Giới hạn Cost Allocation Tags trên AWS Learner Lab

### 2.1. Quy ước gắn Tag trong IaC
Toàn bộ tài nguyên hỗ trợ Tag trong Stack 1 ([01-compute-security-storage.yaml](../infra/cloudformation/01-compute-security-storage.yaml)) và Stack 2 ([02-monitoring-automation.yaml](../infra/cloudformation/02-monitoring-automation.yaml)) đều được gắn đồng bộ các tag quản lý chi phí:

- `Project = aws-auto-incident-remediation`
- `Owner = 24110021-NguyenHuuHuynh` *(trên Lab SV1)* hoặc `Owner = 24110327-LeThiHongThao` *(trên Lab SV2)*
- `Name` *(trên EC2 `auto-remediation-web-app` và Security Group `auto-remediation-web-sg`)*

Nhóm đã kiểm chứng việc gắn tag thực tế qua AWS CLI `aws resourcegroupstaggingapi get-resources` (lưu tại [sv1-w3-06b-tags-audit.png](../evidence/week3/sv1-w3-06b-tags-audit.png) và đối chiếu trong [security-hardening.md](security-hardening.md)).

### 2.2. Ghi nhận trung thực giới hạn Cost Allocation Tags
- Khi mở **Billing and Cost Management → Cost Allocation Tags** trên Lab SV1 (`381492048733`, ngày `31/12/2026`), AWS Console trả về thông báo:
  > **`Access denied — Cost allocation tags are managed at the payer account level.`** (`Cost allocation tags (0)`)
- **Bằng chứng:** [sv1-w4-cost-by-tag.png](../evidence/week4/sv1-w4-cost-by-tag.png).
- **Nguyên nhân:** Tài khoản AWS Academy Learner Lab là member account nằm trong Organization do Vocareum quản lý nên sinh viên không có quyền kích hoạt User-Defined Cost Allocation Tags (`Project`, `Owner`) ở tầng payer account. Do đó Cost Explorer không thể nhóm chi phí trực tiếp theo Tag.
- **Giải pháp thay thế:** Cô lập mỗi tài khoản Lab chỉ chạy duy nhất tài nguyên của đồ án này (không dùng chung với bài lab khác), kết hợp kiểm toán tag bằng `aws resourcegroupstaggingapi get-resources` (do Tag Editor UI cũng bị chặn `resource-explorer:ListResourceTypes`).

---

## 3. 6 biện pháp tối ưu chi phí đã áp dụng trong thiết kế & IaC

| # | Biện pháp tối ưu | Cấu hình cụ thể trong IaC / Repo | Hiệu quả chi phí |
| :-: | :--- | :--- | :--- |
| **1** | **Compute tối giản (`t3.micro` On-Demand)** | `InstanceType` giới hạn `AllowedValues: [t3.nano, t3.micro, t3.small]`, mặc định **`t3.micro`** | Đủ chạy AL2023 + `nginx` + CWAgent + kiểm thử sự cố nhưng tốn chi phí thấp hơn nhiều so với `t3.medium`/`t3.large` |
| **2** | **Default VPC + SSM Session Manager (không NAT Gateway, không Bastion Host)** | Triển khai EC2 trên Default VPC; quản trị hoàn toàn qua **SSM Session Manager** (không mở SSH `22`) | Tránh chi phí cố định lớn của NAT Gateway (`~$32.85/tháng` chưa tính data processing) và không tốn thêm 1 EC2 Bastion |
| **3** | **EBS `8 GiB gp3` + `DeleteOnTermination: true`** | `BlockDeviceMappings`: `/dev/xvda`, `VolumeSize: 8`, `VolumeType: gp3`, `DeleteOnTermination: true` | `gp3` rẻ hơn `~20%` so với `gp2`, dung lượng tối thiểu đủ dùng, tự động xóa ổ khi terminate EC2 tránh ổ đĩa mồ côi |
| **4** | **`EnableDetailedMonitoring: "false"` mặc định** | Biến tham số trong Stack 1 đặt mặc định `"false"`; chỉ truyền `ENABLE_DETAILED_MONITORING=true` trong phiên test `high-cpu` rồi cleanup | Tránh phát sinh phí giám sát chi tiết 1 phút của EC2 ngoài thời điểm kiểm thử tải CPU |
| **5** | **CloudWatch Logs `RetentionInDays: 7`** | Log Group `/aws/ec2/auto-remediation/nginx` đặt `RetentionInDays: 7` (tương ứng cấu hình CWAgent) | Ngăn tích lũy dung lượng log vô hạn gây tăng dần chi phí CloudWatch Logs theo thời gian |
| **6** | **S3 Lifecycle `30` ngày + Cleanup 1 lệnh (`./infra/cleanup.sh`)** | Rule `DeleteExecutionLogsAfter30Days` (`ExpirationInDays: 30`, `AbortIncompleteMultipartUpload: 7` ngày) + script [cleanup.sh](../infra/cleanup.sh) | Tự xóa log SSM cũ, hủy multipart upload dang dở; xóa sạch 2 Stack đưa chi phí duy trì về **`$0`** khi không sử dụng |

---

## 4. So sánh ước tính vận hành 24/7 (30 ngày) vs Thực tế trên Learner Lab

| Hạng mục (`us-east-1`, On-Demand) | Ước tính chạy 24/7 (30 ngày) | Ghi chú |
| :--- | :---: | :--- |
| **EC2 `t3.micro`** *(Linux, 730 giờ)* | `~$7.59/tháng` | `~$0.0104/giờ` |
| **EBS `8 GiB gp3`** | `~$0.64/tháng` | `$0.08/GiB-tháng` |
| **CloudWatch (3 Alarms, Custom Metrics `CWAgent`, Dashboard 7 widgets, Logs 7 ngày)** | `~$3.50–$4.50/tháng` | Mức chính phụ thuộc số custom metric & API dashboard |
| **S3 (logs + lifecycle 30 ngày), SNS (email), SSM Parameter Store & Automation** | `< $0.20/tháng` | Chủ yếu nằm trong mức sử dụng rất thấp / Free Tier |
| **Tổng ước tính chạy liên tục 24/7** | **`~$12–$13/tháng`** | Chưa tính trường hợp dùng thêm NAT Gateway (`+$32.85/tháng`) |
| **Chi phí thực tế ghi nhận trên 2 Learner Lab** | **`$1.42` (SV1) + `$0.04` (SV2) = `$1.46`** | Giảm `~88%–90%` so với chạy 24/7 nhờ **IaC deploy-on-demand & cleanup kịp thời** |

---

## 5. Quy trình & Bằng chứng Cleanup cuối kỳ về `$0` trên cả 2 Lab

### 5.1. Thứ tự dọn dẹp tự động trong [cleanup.sh](../infra/cleanup.sh)
1. Đọc tên S3 Output Bucket từ Stack 1 (`auto-remediation-logs-<AccountID>-us-east-1`) và làm rỗng toàn bộ object (`aws s3 rm --recursive`) để tránh `DELETE_FAILED`.
2. Xóa **Stack 2 (`auto-remediation-monitoring`)** trước vì đang dùng `Fn::ImportValue` tham chiếu từ Stack 1, chờ đạt `DELETE_COMPLETE`.
3. Xóa **Stack 1 (`auto-remediation-core`)**, chờ đạt `DELETE_COMPLETE`.
4. Truy vấn xác nhận không còn active stack nào của đồ án trên Region `us-east-1`.

### 5.2. Bảng bằng chứng Cleanup cuối kỳ trên cả 2 Lab

| Tài khoản AWS Learner Lab | Thời điểm thực thi / kiểm chứng (UTC) | Chi tiết kết quả xóa | Trạng thái tài nguyên còn lại (`us-east-1`) | Bằng chứng |
| :--- | :--- | :--- | :--- | :--- |
| **Lab SV1 (`381492048733`)** — Chạy `./cleanup.sh` | `2026-12-31 07:58:33 UTC` → `08:00:11 UTC` (**1 phút 38 giây**) | • Làm rỗng `s3://auto-remediation-logs-381492048733-us-east-1` (xóa sạch **10** file `stdout`/`stderr`)<br>• `auto-remediation-monitoring` → **`DELETE_COMPLETE`** lúc `2026-12-31T07:58:38.928000+00:00`<br>• `auto-remediation-core` → **`DELETE_COMPLETE`** lúc `2026-12-31T08:00:11.871000+00:00` | Đạt `CLEANUP HOAN TAT! (DELETE_COMPLETE - Chi phi duy tri: $0)` | [sv1-w4-cleanup-complete.png](../evidence/week4/sv1-w4-cleanup-complete.png) |
| **Lab SV1 (`381492048733`)** — Kiểm chứng độc lập | `Thu Dec 31 08:04:10 AM UTC 2026` | Liệt kê lại toàn bộ Active Stacks, Deleted Stacks, EC2, EBS Volumes và Project S3 Buckets | `Active Stacks = 0`<br>`Running/Stopped EC2 = 0`<br>`EBS Volumes = 0`<br>`Project S3 Buckets = 0` | [sv1-w4-cleanup-verify.png](../evidence/week4/sv1-w4-cleanup-verify.png) |
| **Lab SV2 (`452263576120`)** — Kiểm chứng độc lập | `Tue Dec 29 03:15:11 PM UTC 2026` *(đã chạy `./infra/cleanup.sh` ngày `23/12/2026` hết `1 phút 39 giây`)* | Xác nhận sau Cleanup: chi phí từ `Dec-24` đến `Dec-29` = **`$0.00/ngày`** | `Active Stacks = 0`<br>`Running/Stopped EC2 = 0`<br>`EBS Volumes = 0`<br>`Project S3 Buckets = 0` | [sv2-w4-cleanup-verify.png](../evidence/cost-cleanup/sv2-w4-cleanup-verify.png) |
