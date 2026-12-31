# Báo cáo Phân tích & Tổng hợp Kết quả Kiểm thử (Tuần 2 – Tuần 4)

- **Người tổng hợp:** Lê Thị Hồng Thảo – `24110327` (SV2)
- **Đề tài:** Automated Incident Remediation with CloudWatch Alarm & SSM Automation _(Monitoring & Operations)_
- **Môi trường kiểm thử (`us-east-1`):**
  - **Lab SV1 (`381492048733` – Nguyễn Hữu Huynh):** Tài khoản tích hợp E2E chính, Security Hardening & Dashboard live.
  - **Lab SV2 (`452263576120` – Lê Thị Hồng Thảo):** Tài khoản unit-test độc lập, kiểm chứng tái dựng sạch 100% từ IaC (`./infra/deploy.sh` / `./infra/cleanup.sh`) và kiểm thử nhánh lỗi `reboot-ec2`.

---

## 1. Phương pháp đo đạc & Tiêu chí xác thực tự động

Hệ thống được đánh giá định lượng qua 4 mốc thời gian và 2 chỉ số vận hành tiêu chuẩn:

- **T0 (Incident Start):** Thời điểm bắt đầu giả lập sự cố (`test-scripts/simulate-*.sh`) trên EC2.
- **T1 (Alarm Triggered / Automation Started):** Thời điểm CloudWatch Alarm chuyển trạng thái `ALARM` và EventBridge gọi `ssm:StartAutomationExecution`.
- **T2 (Remediation Completed):** Thời điểm SSM Automation Runbook hoàn tất (`Success` hoặc `NotifyFailure`) và gửi email SNS.
- **T3 (Alarm Recovered):** Thời điểm metric trở về dưới ngưỡng và CloudWatch Alarm hồi phục về `OK`.
- **MTTD (Mean Time To Detect) = `T1 - T0`:** Thời gian phát hiện sự cố kể từ khi lỗi xảy ra.
- **MTTR (Mean Time To Remediate) = `T2 - T1`:** Thời gian thực thi tự động hóa khắc phục sự cố.

> **Tiêu chí chứng minh chạy tự động 100% (không bấm Run thủ công):** Mọi lượt kiểm thử E2E đều được đối chiếu chéo giữa `aws ssm describe-automation-executions` và **CloudTrail Event History**, xác nhận trường `Executed by = arn:aws:sts::<AccountId>:assumed-role/LabRole/<session-id>` (do EventBridge tự kích hoạt), phân biệt rõ với các lượt unit-test / edge-case thủ công (`assumed-role/voclabs/user...`).

---

## 2. Bảng tổng hợp kết quả kiểm thử qua các giai đoạn

### 2.1. Giai đoạn Tuần 2 — E2E đầy đủ cả 3 kịch bản (Bản dựng CLI/thủ công, Lab `381492048733`)

| Kịch bản sự cố                     | Chuỗi kích hoạt (Alarm → Rule → Runbook)                         | Execution ID (`LabRole`)               |    MTTD (`T1 - T0`)    |    MTTR (`T2 - T1`)     | Thời gian hồi phục `OK` (`T3`) | Kết quả & Bằng chứng                                                                                                                                |
| :--------------------------------- | :--------------------------------------------------------------- | :------------------------------------- | :--------------------: | :---------------------: | :----------------------------: | :-------------------------------------------------------------------------------------------------------------------------------------------------- |
| **1. Dead Service** (`nginx` dừng) | `alarm-nginx-down` → `rule-alarm-nginx-down` → `restart-service` | `4e584034-8320-48e0-8d53-ac35069e9a7e` |  **~1 phút** _(1/1p)_  |       **5.66 s**        |       ~1–2 phút sau `T2`       | **`Success`** — PID `3 → 0 → 3`, HTTP `200`, log `stdout` S3, CloudTrail `SendCommand`, 2 email SNS (`sv1-w2-12`, `sv1-w2-14b`, `sv1-w2-16`)        |
| **2. Full Disk** (ổ `/` > 80%)     | `alarm-high-disk` → `rule-alarm-high-disk` → `clean-disk`        | `839c7caf-2ac1-43a7-b23b-0108f08e8efb` |  **~1 phút** _(1/1p)_  |       **3.98 s**        |        ~1 phút sau `T2`        | **`Success`** — Đĩa `/` giảm từ `~86% → ~24%`, log `stdout` S3, CloudTrail `SendCommand`, 2 email SNS (`sv1-w2-13`, `sv1-w2-14b`, `sv1-w2-16`)      |
| **3. High CPU** (CPU > 80% 2/2p)   | `alarm-high-cpu` → `rule-alarm-high-cpu` → `reboot-ec2`          | `981c3c4c-8b6c-4612-9175-c14e0c51d5c0` | **~2–3 phút** _(2/2p)_ | **1.14 s** _(API call)_ |       ~3–4 phút sau `T2`       | **`Success`** — Gọi `ec2:RebootInstances`, CPU từ `100% → < 1%`, CloudTrail `RebootInstances`, 2 email SNS (`sv1-w2-14`, `sv1-w2-14b`, `sv1-w2-16`) |

### 2.2. Giai đoạn Tuần 3 — Tái dựng 100% bằng CloudFormation IaC & Kiểm thử Edge-case / Failure Path

| Hạng mục kiểm thử                                               |    Tài khoản AWS     | Execution ID / Stack                                    |            Thời lượng / MTTR            | Hành vi & Kết quả kiểm chứng                                                                                                                                                                                                                        | Minh chứng                                                                                                                                                                                                 |
| :-------------------------------------------------------------- | :------------------: | :------------------------------------------------------ | :-------------------------------------: | :-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | :--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Tái dựng sạch 2 CFN Stacks (`./infra/deploy.sh`)**            | `452263576120` (SV2) | `auto-remediation-core` + `auto-remediation-monitoring` |      ~2–3 phút _(toàn bộ hạ tầng)_      | Tự lấy Default VPC `vpc-0fb8ddbbde7c5cc9`, dựng mới EC2 `i-0b61ae0254edbf281`, `UserData` tự cài `nginx` + CWAgent, Dashboard & 3 Alarms lên `OK`                                                                                                   | [sv2-w3-02](../evidence/week3/sv2-w3-02-clean-deploy-stacks.png), [sv2-w3-03](../evidence/week3/sv2-w3-03-sv2-dashboard-alarms.png)                                                                        |
| **IaC E2E: `restart-service` tự chạy (Lab SV2)**                | `452263576120` (SV2) | `dfd8e107-07dc-49c2-a5cf-f65a4dbc293e` (`LabRole`)      |    **6.0 s** (`08:26:11 → 08:26:17`)    | Tự kích hoạt qua EventBridge ngay sau deploy, `Success`, lưu `stdout` lên S3 `ssm-logs/restart-service/6b331f68-.../stdout`                                                                                                                         | [sv2-w3-03](../evidence/week3/sv2-w3-03-sv2-dashboard-alarms.png), [sv2-w3-05](../evidence/week3/sv2-w3-05-cleanup-delete-complete.png)                                                                    |
| **IaC E2E: `restart-service` + Dashboard live (Lab SV1)**       | `381492048733` (SV1) | `b4ec524a-...` & `27b8a338-...` (`LabRole`)             |  **6.0 s** / lượt (`08:46` & `08:56`)   | Dashboard `AutoRemediation-Dashboard` hiện live PID `3 → 0`, `alarm-nginx-down` đỏ `ALARM`, cả 2 lượt tự hồi phục `Success`, khớp CloudTrail `SendCommand`                                                                                          | [sv1-w3-08](../evidence/week3/sv1-w3-08-cw-dashboard-live.png), [sv1-w3-09](../evidence/week3/sv1-w3-09-edge-case-failure-sns-s3.png), [sv1-w3-10](../evidence/week3/sv1-w3-10-e2e-cloudtrail-cleanup.png) |
| **Edge-case 1: Lỗi cấu hình `nginx` & `clean-disk` idempotent** | `381492048733` (SV1) | CloudTrail `Automation-915e4a2b-...` & `52cf1796-...`   |      `16:24:30` & `16:25:10 UTC+7`      | Dùng `simulate-nginx-config-error.sh` chèn lỗi cú pháp kích hoạt nhánh `onFailure`, sau đó `restore` xác nhận tự phục hồi; chạy `clean-disk` khi đĩa sạch (`~23.3%`) không lỗi, không xóa nhầm file hệ thống                                        | [simulate-nginx-config-error.sh](../test-scripts/simulate-nginx-config-error.sh), [sv1-w3-10](../evidence/week3/sv1-w3-10-e2e-cloudtrail-cleanup.png)                                                      |
| **Edge-case 2: `reboot-ec2` sai `InstanceId`**                  | `452263576120` (SV2) | `b10e8609-66bc-4760-ba2c-b0a71a884edb`                  |      **< 1.0 s** (`08:49:16 GMT`)       | Truyền `i-0000000000000000` → Bước 1 `RebootEC2Instance` = **`Failed`** (`InvalidInstanceID.Malformed`), nhánh `onFailure` chạy Bước 2 `NotifyFailure` = **`Success`**, Bước 3 `NotifySuccess` = `Pending`, nhận email `[Auto-Remediation][FAILED]` | [sv2-w3-04](../evidence/week3/sv2-w3-04-reboot-failure-edge-case.png), [sv2-w3-04b](../evidence/week3/sv2-w3-04b-reboot-failure-email.png)                                                                 |
| **Dọn dẹp 1 lệnh (`./infra/cleanup.sh`)**                       | `452263576120` (SV2) | Stack 2 → Stack 1                                       | **1 phút 39 s** (`08:54:07 → 08:55:46`) | Tự làm rỗng S3, xóa Stack 2 (`08:54:13`) rồi Stack 1 (`08:55:46`), cả 2 đạt **`DELETE_COMPLETE`**, chi phí duy trì `$0`                                                                                                                             | [sv2-w3-05](../evidence/week3/sv2-w3-05-cleanup-delete-complete.png)                                                                                                                                       |

### 2.3. Giai đoạn Tuần 4 — Overall E2E Test trên bản IaC cuối cùng (Lab `381492048733`, `31/12/2026`)

> Phiên kiểm thử tổng thể cuối kỳ trên EC2 `i-0ed5503d4f89fa746` (`ENABLE_DETAILED_MONITORING=true`), đối chiếu chéo qua SSM Automation, `AutoRemediation-Dashboard`, CloudTrail Event History, S3 `stdout` và Gmail SNS.

| Kịch bản (Bản IaC cuối)                         | Execution ID (`LabRole`)               | Thời gian thực thi (GMT) |            MTTR            | Kết quả                                                                                                                                        | Ảnh minh chứng (`evidence/week4/`)                                                                                                      |
| :---------------------------------------------- | :------------------------------------- | :----------------------: | :------------------------: | :--------------------------------------------------------------------------------------------------------------------------------------------- | :-------------------------------------------------------------------------------------------------------------------------------------- |
| Dead Service (`restart-service`)                | `e4048827-d3b8-4781-87bf-8ba795077694` |  `06:36:52 → 06:36:57`   |        **`5.0 s`**         | **`Success`** (`2/2` bước, `NotifyFailure: Pending`); PID `3 → 0 → 3`; email SNS `13:36`; log `stdout` S3                                      | [sv1-w4-02](../evidence/week4/sv1-w4-02-e2e-iac-dead-service.png), [sv1-w4-06](../evidence/week4/sv1-w4-06-sns-s3-cloudtrail-final.png) |
| Full Disk (`clean-disk`)                        | `e39b3d4f-c871-45b8-8165-1032f8ed580a` |  `06:42:39 → 06:42:42`   |        **`3.0 s`**         | **`Success`** (`2/2` bước, `NotifyFailure: Pending`); đĩa `/` giảm **`85.98% → 21.99%`**; email SNS `13:42`                                    | [sv1-w4-03](../evidence/week4/sv1-w4-03-e2e-iac-full-disk.png), [sv1-w4-06](../evidence/week4/sv1-w4-06-sns-s3-cloudtrail-final.png)    |
| High CPU (`reboot-ec2`, Detailed Monitoring ON) | `770b9da9-d791-405a-b6e5-1882d90db905` |  `06:48:40 → 06:48:41`   | **`~1.0 s`** _(API + SNS)_ | **`Success`** (`2/2` bước); CPU `100% → 0.72%`; khớp CloudTrail `RebootInstances` (`13:48:40 UTC+7`, `Automation-770b9da9`); email SNS `13:48` | [sv1-w4-04](../evidence/week4/sv1-w4-04-e2e-iac-high-cpu.png), [sv1-w4-06](../evidence/week4/sv1-w4-06-sns-s3-cloudtrail-final.png)     |
| Metric Filter `nginx-5xx-count` + Dashboard     | `AutoRemediation-Dashboard`            |   `05:45 → 07:35 UTC`    |             —              | **`3/3` Alarms về `OK`**; 3 EventBridge Rules đều `1 Invocation / 0 FailedInvocations`; `Nginx5xxCount = 0`                                    | [sv1-w4-05](../evidence/week4/sv1-w4-05-dashboard-5xx-summary.png)                                                                      |

---

## 3. Phân tích kỹ thuật chuyên sâu

### 3.1. Phân tích thời gian phát hiện sự cố (MTTD): `~1 phút` vs `~2–3 phút`

- **Kịch bản Dead Service (`alarm-nginx-down`) và Full Disk (`alarm-high-disk`)** có MTTD thực đo ổn định khoảng **~1 phút** do CloudWatch Agent thu thập metric mỗi `60s` (`metrics_collection_interval: 60`) và Alarm cấu hình `Period = 60s, EvaluationPeriods = 1`. Đây là sự cân bằng hợp lý giữa tốc độ phản ứng và chi phí (không dùng high-resolution metric `10s` vốn tốn phí cao hơn trên AWS Learner Lab).
- **Kịch bản High CPU (`alarm-high-cpu`)** có MTTD khoảng **~2–3 phút** do thiết kế chủ đích `Period = 60s, EvaluationPeriods = 2` (yêu cầu CPU vượt `80%` trong **2 chu kỳ liên tiếp**). Thiết kế này ngăn ngừa **false positive** (tránh reboot máy chủ oan khi CPU chỉ tăng đột biến vài giây lúc khởi chạy dịch vụ hoặc cập nhật gói).
- **Đánh đổi chi phí với Detailed Monitoring:** Mặc định EC2 Basic Monitoring chỉ gửi `CPUUtilization` mỗi `5 phút`. Do đó trong Stack 1, tham số `EnableDetailedMonitoring` được đặt mặc định là `"false"` để bảo vệ ngân sách Lab, và chỉ truyền `ENABLE_DETAILED_MONITORING=true` khi chạy test tải CPU `60s`.

### 3.2. Phân tích thời gian khắc phục (MTTR) & So sánh kiến trúc Runbook

- **`reboot-ec2` có MTTR ngắn nhất (`1.14 s`):** Runbook sử dụng hành động `aws:executeAwsApi` gọi thẳng **EC2 Control Plane API (`ec2:RebootInstances`)**, bỏ qua hoàn toàn tầng hệ điều hành và SSM Agent. Ưu điểm lớn nhất là khi EC2 bị treo CPU `100%` (SSM Agent không kịp phản hồi), lệnh reboot vẫn thực thi thành công ngay lập tức. Lưu ý rằng `1.14 s` là thời gian API chấp nhận lệnh; thời gian thực tế để OS khởi động lại và Alarm hồi về `OK` (`T3`) là khoảng `3–4 phút`.
- **`clean-disk` (`3.98 s`) và `restart-service` (`5.66–6.0 s`):** Cả 2 runbook chạy ở tầng hệ điều hành qua `aws:runCommand` (`AWS-RunShellScript`), do đó có độ trễ lớn hơn vì phải gửi lệnh qua SSM Agent, thực thi shell script, lưu `stdout`/`stderr` lên S3 và publish SNS. Riêng `restart-service` lâu hơn ~`2 s` so với `clean-disk` vì có bước `sleep 2` + `systemctl is-active nginx` + `curl -sfI http://localhost` để **xác minh thực sự dịch vụ đã phục vụ HTTP 200** trước khi báo `[SUCCESS]`.
- **So sánh Tuần 2 (dựng tay) vs Tuần 3 (IaC):** MTTR của `restart-service` gần như không đổi (`5.66 s` ở Tuần 2 vs `6.0 s` ở Tuần 3 trên cả Lab SV1 và Lab SV2), chứng tỏ việc đóng gói bằng CloudFormation không gây suy giảm hiệu năng runtime mà lại nâng độ tin cậy tái triển khai lên 100%.

### 3.3. Tại sao `TreatMissingData: breaching` chỉ áp dụng cho `alarm-nginx-down`?

- Với `alarm-nginx-down`, khi tiến trình `nginx` chết hoàn toàn hoặc bị lỗi khiến plugin `procstat` không xuất điểm dữ liệu, nếu để mặc định `missing`, CloudWatch Alarm sẽ kẹt ở trạng thái `INSUFFICIENT_DATA` và **không bao giờ kích hoạt EventBridge**. Đặt `TreatMissingData: breaching` đảm bảo mất dữ liệu cũng được coi là vi phạm ngưỡng để kích hoạt tự phục hồi.
- **Tác dụng phụ thực tế đã kiểm chứng:** Khi cố ý Stop/Terminate EC2 (ví dụ ở Tuần 2 trên Lab SV2), `alarm-nginx-down` sẽ tự chuyển `ALARM` sau 1 phút. Giải pháp vận hành chuẩn của nhóm (đã ghi rõ trong `README.md`) là gọi `aws cloudwatch disable-alarm-actions --alarm-names alarm-nginx-down` trước khi Stop EC2 bảo trì.
- Ngược lại, `alarm-high-disk` và `alarm-high-cpu` bắt buộc đặt `TreatMissingData: notBreaching` để tránh kích hoạt `clean-disk` hoặc `reboot-ec2` vô ích khi máy chủ đang tắt hoặc tạm gián đoạn gửi metric.

### 3.4. Cơ chế xử lý lỗi (`onFailure`, `isEnd: true`) & Tính Idempotent

- **Tránh lỗi rơi nhánh bằng `isEnd: true`:** Trong SSM Automation `schemaVersion: "0.3"`, các bước chạy tuần tự từ trên xuống dưới. Nếu bước `NotifySuccess` không khai báo `isEnd: true`, sau khi gửi email `[SUCCESS]` runbook sẽ chạy tiếp xuống bước `NotifyFailure` và gửi thêm email `[FAILED]`. Việc gắn `isEnd: true` cho cả 2 bước đã được chứng minh thực tế trên Execution `b10e8609-...` (`sv2-w3-04`): khi `RebootEC2Instance` gặp lỗi `InvalidInstanceID.Malformed`, luồng nhảy sang `NotifyFailure` (`Success`) và giữ nguyên `NotifySuccess` ở trạng thái `Pending`.
- **Tránh vòng lặp thất bại thầm lặng:** Khi `nginx` lỗi cú pháp cấu hình (`simulate-nginx-config-error.sh`), `systemctl restart nginx` trả exit code khác `0` → Runbook lập tức chuyển nhánh `NotifyFailure`, gửi cảnh báo `[FAILED]` kèm đường dẫn `stderr` trên S3 để quản trị viên can thiệp thay vì báo thành công giả.
- **Tính Idempotent của `clean-disk`:** Lệnh dọn chỉ xóa đích danh mẫu file kiểm thử (`/tmp/disk-fill-*.bin`, `/var/log/test-fill-*.log`), cache gói (`dnf clean all`) và giới hạn log journal (`--vacuum-size=50M`), tuyệt đối không dùng `rm -rf /tmp/*`, nên khi chạy lặp lại lúc ổ đĩa đang sạch (`~23%`) vẫn an toàn và không ảnh hưởng socket hay SSM Agent.

### 3.5. Khả năng quan sát (Observability) & Audit khép kín

- **CloudWatch Dashboard (`AutoRemediation-Dashboard`):** Hội tụ 7 widgets trên 1 màn hình duy nhất (Trạng thái 3 Alarms, CPU, Disk, Nginx PID, EventBridge `Invocations`/`FailedInvocations`, `Nginx5xxCount` và bảng CloudWatch Logs Insights 25 dòng log mới nhất), giúp rút ngắn thời gian chẩn đoán sự cố trực quan.
- **Metric Filter (`nginx-5xx-count`):** Tự động trích xuất mã lỗi HTTP `5xx` từ `/aws/ec2/auto-remediation/nginx` đẩy về custom metric `AutoRemediation/Nginx/Nginx5xxCount` (`DefaultValue: 0`), mở rộng khả năng phát hiện lỗi tầng ứng dụng (không chỉ lỗi dừng tiến trình).
- **Chuỗi Audit:** Mọi hành động tự động đều để lại dấu vết đối chiếu chéo qua 4 nguồn độc lập: CloudWatch Alarm History, SSM Automation Executions (`LabRole`), S3 Output Logs (`stdout`/`stderr`, SSE-S3, Lifecycle 30 ngày) và CloudTrail Event History (`StartAutomationExecution`, `SendCommand`, `RebootInstances`).

---

## 4. Xác nhận Chi phí & Dọn dẹp cuối kỳ trên Lab SV2 (`452263576120`)

Kiểm tra thực tế ngày `29/12/2026` trên AWS Learner Lab SV2 (`452263576120`, `us-east-1`):

| Hạng mục kiểm tra                                                        | Kết quả thực tế                                                                                                                                                               | Bằng chứng                                                                      |
| :----------------------------------------------------------------------- | :---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | :------------------------------------------------------------------------------ |
| **Cost Explorer (`2026-12-01` → `2026-12-29`, Daily, Group by Service)** | Tổng chi phí cả tháng: **`$0.04`** (`Dec 16`: `$0.01`, `Dec 23`: `$0.03` gồm `Systems Manager` `$0.02` + `EC2-Instances` `$0.01`). Từ `Dec 24` đến `Dec 29`: **`$0.00`/ngày** | [sv2-w4-cost-lab2.png](../evidence/cost-cleanup/sv2-w4-cost-lab2.png)           |
| **Kiểm chứng Cleanup cuối kỳ (`us-east-1`)**                             | `Active CloudFormation Stacks = 0`, `Running/Stopped EC2 = 0`, `EBS Volumes = 0`, `Project S3 Buckets = 0` (`Tue Dec 29 15:15:11 UTC 2026`)                                   | [sv2-w4-cleanup-verify.png](../evidence/cost-cleanup/sv2-w4-cleanup-verify.png) |
