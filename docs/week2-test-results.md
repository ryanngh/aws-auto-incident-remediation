# Kết quả kiểm thử Tuần 2 (Week 2 Test Results)

- **Người tổng hợp:** Lê Thị Hồng Thảo – `24110327` (SV2)
- **Ngày kiểm thử:** `16/12/2026`
- **Account tích hợp E2E chính:** `381492048733` (SV1 – Nguyễn Hữu Huynh, Region `us-east-1`, EC2 `i-0a8e732afe61d4cd8`)
- **Account unit-test song song:** `452263576120` (SV2 – Lê Thị Hồng Thảo, Region `us-east-1`, EC2 `i-07a2c43d44bb7c044`)

---

## 1. Giải thích chỉ số đo đạc

- **T0 (Incident Start):** Thời điểm bắt đầu kích hoạt sự cố bằng script `test-scripts/simulate-*.sh` trên EC2 (đối chiếu đồ thị metric CloudWatch).
- **T1 (Alarm Triggered / Automation Started):** Thời điểm CloudWatch Alarm chuyển sang `ALARM` và EventBridge gọi `StartAutomationExecution` bằng `LabRole` (lấy từ `aws ssm describe-automation-executions` & *CloudTrail Event History*).
- **T2 (Remediation Completed):** Thời điểm SSM Automation Execution hoàn tất (`Success`) và gửi email thông báo qua SNS.
- **T3 (Alarm Recovered):** Thời điểm CloudWatch Alarm hồi phục về `OK` trên đồ thị CloudWatch.
- **MTTD (Mean Time To Detect):** `T1 - T0` *(thời gian phát hiện sự cố kể từ lúc lỗi xảy ra)*.
- **MTTR (Mean Time To Remediate):** `T2 - T1` *(thời gian thực thi Runbook tự động khắc phục sự cố)*.

---

## 2. Kết quả Unit-test từng thành phần (trước khi chạy E2E)

*(Chạy thủ công để xác nhận từng Runbook & Direct Alarm Alert hoạt động đúng trước khi nối EventBridge)*

| Thành phần kiểm thử | AWS Account | Đối tượng test | Execution ID / Người chạy | Thời gian chạy (UTC → UTC+7) | Thời lượng | Kết quả | Minh chứng |
| :--- | :---: | :--- | :--- | :---: | :---: | :---: | :--- |
| Runbook `restart-service` (Hữu Huynh) | `381492048733` | EC2 `i-0a8e732afe61d4cd8` | `7de56e98-...be76` (`voclabs/24110021`) | `04:24:00.418 → 04:24:06.947` (`11:24:00 → 11:24:06`) | **6.53 s** | `Success` | `evidence/week2/sv1-w2-07-ssm-unit-test-success.png`, `sv1-w2-08-unit-test-s3-logs.png`, `sv1-w2-09a/b` |
| Runbook `clean-disk` (Hữu Huynh) | `381492048733` | EC2 `i-0a8e732afe61d4cd8` | `4ef6dcbf-...aac9` (`voclabs/24110021`) | `04:25:21.577 → 04:25:25.487` (`11:25:21 → 11:25:25`) | **3.91 s** | `Success` | `evidence/week2/sv1-w2-07-ssm-unit-test-success.png`, `sv1-w2-08-unit-test-s3-logs.png`, `sv1-w2-10a/b` |
| Runbook `reboot-ec2` (Hồng Thảo) | `452263576120` | EC2 `i-07a2c43d44bb7c044` | `f21ca5cb-...bf0d` (`voclabs/24110327`) | `05:04:59 → 05:05:00` (`12:04:59 → 12:05:00`) | **~1.0 s** | `Success` | `evidence/week2/sv2-w2-01-reboot-runbook-exec.png`, `sv2-w2-01a/b`, `sv2-w2-02-sv2-cloudtrail-reboot.png` |
| Direct Alarm Alert (`set-alarm-state`) (Hồng Thảo) | `452263576120` | `alarm-high-cpu` | `voclabs/24110327` | `06:26:40` (`13:26:40`) | Tức thì | `ALARM` + nhận email SNS | `evidence/week2/sv2-w2-04-alarm-test-state.png`, `sv2-w2-05-sv2-sns-e2e-inbox.png` |

---

## 3. Kết quả kiểm thử End-to-End (E2E) tự động hoàn toàn cả 3 kịch bản (Lab `381492048733`)

> **Bằng chứng chạy tự động 100% (không bấm Run tay):** Trong bảng `DescribeAutomationExecutions` và CloudTrail Event History, cả 3 lượt E2E đều có trường `Executed by = arn:aws:sts::381492048733:assumed-role/LabRole/<session-id>` (do **EventBridge** kích hoạt tự động khi Alarm chuyển `ALARM`), khác biệt rõ với 2 lượt unit-test thủ công trước đó (`assumed-role/voclabs/user5710674=24110021@...`).

| Kịch bản | Alarm → EventBridge → Runbook | Execution ID (`LabRole`) | T0 *(ước lượng trên đồ thị, UTC)* | T1 *(Start Automation, UTC / UTC+7)* | T2 *(Runbook `Success`, UTC / UTC+7)* | T3 *(Alarm về `OK`, UTC+7)* | MTTD *(~`T1 - T0`)* | MTTR *(`T2 - T1`)* | Minh chứng & Log |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| **1. Dead Service** (`nginx` dừng) | `alarm-nginx-down` → `rule-alarm-nginx-down` → `restart-service` | `4e584034-8320-48e0-8d53-ac35069e9a7e` | ~`07:22` (`14:22`) | `07:23:19.091` (`14:23:19`) | `07:23:24.751` (`14:23:24`) | ~`14:24–14:25` | **~1 phút** *(chu kỳ 1/1p)* | **5.66 s** | `sv1-w2-12-e2e-dead-service.png`, `sv1-w2-14b`, `sv1-w2-15`, `sv1-w2-16` (`StartAutomationExecution` + `SendCommand`), S3 `ssm-logs/restart-service/` |
| **2. Full Disk** (đầy đĩa > 80%) | `alarm-high-disk` → `rule-alarm-high-disk` → `clean-disk` | `839c7caf-2ac1-43a7-b23b-0108f08e8efb` | ~`07:26` (`14:26`) | `07:27:22.329` (`14:27:22`) | `07:27:26.309` (`14:27:26`) | ~`14:28` | **~1 phút** *(chu kỳ 1/1p)* | **3.98 s** | `sv1-w2-13-e2e-full-disk.png`, `sv1-w2-14b`, `sv1-w2-15`, `sv1-w2-16` (`StartAutomationExecution` + `SendCommand`), S3 `ssm-logs/clean-disk/` |
| **3. High CPU** (CPU > 80% 2/2p) | `alarm-high-cpu` → `rule-alarm-high-cpu` → `reboot-ec2` | `981c3c4c-8b6c-4612-9175-c14e0c51d5c0` | ~`07:30` (`14:30`) | `07:32:53.403` (`14:32:53`) | `07:32:54.541` (`14:32:54`) | ~`14:36–14:37` | **~2–3 phút** *(chu kỳ 2/2p)* | **1.14 s** *(API reboot)* | `sv1-w2-14-e2e-high-cpu.png`, `sv1-w2-14b`, `sv1-w2-15`, `sv1-w2-16` (`StartAutomationExecution` + `RebootInstances`) |

---

## 4. Phân tích kết quả & Đối chiếu log (CloudWatch / CloudTrail / S3 / SNS)

1. **Kịch bản 1 — Dead Service (`restart-service`):**
   - Đồ thị `procstat_lookup_pid_count` (`sv1-w2-12`) tụt từ `3` tiến trình `nginx` xuống `0` lúc ~`07:22 UTC`; sau 1 chu kỳ đánh giá (60s), `alarm-nginx-down` kích hoạt EventBridge chạy `restart-service` lúc `07:23:19 UTC` và hoàn tất sau **5.66 giây** (`07:23:24 UTC`).
   - CloudTrail (`sv1-w2-16`) ghi nhận đủ cặp sự kiện `StartAutomationExecution` và `SendCommand` lúc `14:23:19 UTC+7`. Hộp thư nhận đủ 2 email (`ALARM: "alarm-nginx-down"` và `[Auto-Remediation][SUCCESS] restart-service`) ngay lúc `14:23`.
2. **Kịch bản 2 — Full Disk (`clean-disk`):**
   - Đồ thị `disk_used_percent` (`sv1-w2-13`) tăng vọt từ ~`24%` lên **~`86%`** (đúng mục tiêu của `simulate-full-disk.sh` và không vượt chốt an toàn `92%`); `alarm-high-disk` kích hoạt `clean-disk` lúc `07:27:22 UTC` và dọn sạch sau **3.98 giây** (`07:27:26 UTC`), dung lượng `/` lập tức giảm về ~`24%` và Alarm hồi về `OK` lúc `14:28`.
   - CloudTrail (`sv1-w2-16`) ghi nhận `StartAutomationExecution` và `SendCommand` lúc `14:27:22 UTC+7`; email `ALARM` + `[SUCCESS] clean-disk` đến lúc `14:27`.
3. **Kịch bản 3 — High CPU (`reboot-ec2`):**
   - Để `alarm-high-cpu` đánh giá đúng chu kỳ `2/2` phút (`period=60s`), EC2 được bật tạm **Detailed Monitoring** trong lúc test và tắt lại cuối buổi để tối ưu chi phí.
   - Đồ thị `CPUUtilization` (`sv1-w2-14`) tăng lên `100%` liên tục 2 phút (`07:30 → 07:32 UTC`); `alarm-high-cpu` kích hoạt `reboot-ec2` lúc `07:32:53 UTC` và gọi API `ec2:RebootInstances` hoàn tất sau **1.14 giây** (`07:32:54 UTC`). Sau reboot, tiến trình tạo tải CPU tự dừng, CPU giảm về `< 1%` và Alarm hồi về `OK` lúc `14:36–14:37`.
   - CloudTrail (`sv1-w2-16`) ghi nhận `StartAutomationExecution` (`14:32:53`) và `RebootInstances` (`14:32:54`, `i-0a8e732afe61d4cd8`); email `ALARM` + `[SUCCESS] reboot-ec2` đến lúc `14:32`.
4. **Dọn dẹp sau kiểm thử:**
   - Lab Hữu Huynh (`381492048733`): đã tắt Detailed Monitoring và **Stop** EC2 `auto-remediation-web-app` (`sv1-w2-17-ec2-stopped-cleanup.png`).
   - Lab Hồng Thảo (`452263576120`): đã **Terminate** EC2 test `auto-remediation-test-sv2` (`sv2-w2-03-sv2-ec2-terminated.png`) và xóa 3 CloudWatch Alarm test.
