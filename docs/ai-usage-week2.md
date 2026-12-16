# Nhật ký sử dụng AI (AI Usage Declaration) - Tuần 2

- **Đề tài:** Automated Incident Remediation with CloudWatch Alarm & SSM Automation
- **Sinh viên thực hiện:**
  - **SV1:** Nguyễn Hữu Huynh (`24110021`)
  - **SV2:** Lê Thị Hồng Thảo (`24110327`)

---

## Phần 1: Sinh viên 1 - Nguyễn Hữu Huynh (`24110021`)

### 1.1. Thiết kế cấu hình CloudWatch Agent (`runbooks/cloudwatch-agent-config.json`) thu thập `disk`, `procstat` và CloudWatch Logs

**AI TOOL:** Google Gemini 4 Neon (High)

**PROMPT**

> Đọc requirement và rubric sau đó viết file cấu hình `runbooks/cloudwatch-agent-config.json`:
>
> - `metrics_collected.disk`: đo `disk_used_percent` cho `resources: ["/"]`, `measurement: ["used_percent"]`, bật `ignore_file_system_types` (`sysfs`, `devtmpfs`, `tmpfs`, `squashfs`, `overlay`) để không ra nhiều ổ ảo gây nhiễu.
> - `metrics_collected.procstat`: theo dõi `exe: "nginx"`, lấy metric `pid_count` (`procstat_lookup_pid_count`).
> - `aggregation_dimensions`: cấu hình gọn `[ ["InstanceId"] ]` để CloudWatch Alarm khớp chính xác Dimension.
> - `logs.logs_collected.files`: đẩy `/var/log/nginx/access.log` và `/var/log/nginx/error.log` lên Log Group `/aws/ec2/auto-remediation/nginx`.

**AI TẠO RA**

Cấu trúc JSON cho CloudWatch Agent trên Amazon Linux 2023 với các điểm chính:

- Đặt `metrics_collection_interval: 60` (tránh phí high-resolution metric) và `run_as_user: "root"` để Agent đọc được `/var/log/nginx/*.log` không bị lỗi phân quyền.
- Gom metric trong namespace `CWAgent` bằng `append_dimensions: { "InstanceId": "${aws:InstanceId}" }` và `aggregation_dimensions: [["InstanceId"]]` giúp Alarm không cần khai báo các dimension phức tạp (`device`, `fstype`, `path`, `pid_finder`).
- Đặt `retention_in_days: 7` cho Log Group `/aws/ec2/auto-remediation/nginx` để tối ưu chi phí lưu trữ.

```json
{
  "agent": {
    "metrics_collection_interval": 60,
    "run_as_user": "root"
  },
  "metrics": {
    "namespace": "CWAgent",
    "append_dimensions": { "InstanceId": "${aws:InstanceId}" },
    "aggregation_dimensions": [["InstanceId"]],
    "metrics_collected": {
      "disk": {
        "measurement": ["used_percent"],
        "resources": ["/"],
        "ignore_file_system_types": [
          "sysfs",
          "devtmpfs",
          "tmpfs",
          "squashfs",
          "overlay"
        ]
      },
      "procstat": [{ "exe": "nginx", "measurement": ["pid_count"] }]
    }
  }
}
```

**SV ĐÃ SỬA/KIỂM CHỨNG**

- Tự tạo file cấu hình tại `/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json` trên EC2 `auto-remediation-web-app` (`i-0a8e732afe61d4cd8`, Lab `381492048733`) qua SSM Session Manager (xử lý lỗi thiếu quyền ghi bằng `sudo nano`).
- Chạy `amazon-cloudwatch-agent-ctl -a fetch-config -m ec2 -s` xác nhận `Configuration validation succeeded` và `"status": "running"` (`evidence/week2/sv1-w2-01-ec2-cwagent-running.png`).
- Kiểm tra bằng cả AWS CLI (`aws cloudwatch list-metrics --namespace CWAgent`) và giao diện CloudWatch Console thấy lên đúng 2 metric `procstat_lookup_pid_count = 3` và `disk_used_percent = 24.38%` ở nhóm duy nhất `InstanceId`, cùng log `nginx-access` chảy thật về `/aws/ec2/auto-remediation/nginx` (`sv1-w2-02` đến `sv1-w2-04`).

---

### 1.2. Viết 2 SSM Automation Runbooks mức hệ điều hành (`restart-service.yaml`, `clean-disk.yaml`)

**AI TOOL:** Google Gemini 4 Neon (High)

**PROMPT**

> Hướng dẫn chi tiết triển khai 2 SSM Automation Runbooks (`schemaVersion: "0.3"`) là `restart-service.yaml` (khởi động lại `nginx`, kiểm tra `is-active` và `curl`) và `clean-disk.yaml` (xóa file giả lập, dọn cache `dnf` và `journalctl`, in `df -h /` trước và sau) dùng `aws:runCommand`, lưu `stdout` lên S3 và gửi thông báo `onSuccess` / `onFailure` qua SNS.

**AI TẠO RA**

2 file YAML `schemaVersion: "0.3"` sử dụng `assumeRole: "{{ AutomationAssumeRole }}"` (`LabRole`), trong đó:

- Bước chính dùng `aws:runCommand` (`AWS-RunShellScript`) có `OutputS3BucketName`, `OutputS3KeyPrefix` và `onFailure: "step:NotifyFailure"`.
- Với `restart-service.yaml`: dùng `sudo systemctl status nginx --no-pager || true` trước khi restart để bước kiểm tra trạng thái không bị dừng sớm khi `nginx` đang tắt, sau đó kiểm tra lại bằng `systemctl is-active nginx` và `curl -sfI http://localhost`.
- Với `clean-disk.yaml`: xóa đích danh `/tmp/disk-fill-*.bin /var/log/test-fill-*.log` kết hợp `dnf clean all` và `journalctl --vacuum-size=50M` (tránh `rm -rf /tmp/*` gây hỏng socket/agent).
- Cả 2 bước `NotifySuccess` và `NotifyFailure` (`aws:executeAwsApi` → `sns:Publish`) đều gắn `isEnd: true` để tránh rơi từ nhánh Success xuống nhánh Failure.

**SV ĐÃ SỬA/KIỂM CHỨNG**

- Lưu 2 file `runbooks/restart-service.yaml`, `runbooks/clean-disk.yaml` vào repo, kiểm tra cú pháp YAML và tạo 2 Automation Document đúng tên trên AWS Systems Manager (`381492048733`, `us-east-1`, gắn đủ Tag `Project` và `Owner`).
- Tự unit-test thủ công bằng cách dừng `nginx` và tạo file rác `200MB` (`/tmp/disk-fill-unit-test.bin`), sau đó chạy `aws ssm start-automation-execution` cho từng Runbook.
- Xác nhận cả 2 Execution đều `Success` (`restart-service` mất 6s, `clean-disk` mất 4s), xuất file `stdout`/`stderr` lên S3 `auto-remediation-logs-381492048733-us-east-1/ssm-logs/...` và gửi đúng 1 email `[SUCCESS]` về cả 2 hộp thư `24110021` & `24110327` (`sv1-w2-06` đến `sv1-w2-10b`).

---

## Phần 2: Sinh viên 2 - Lê Thị Hồng Thảo (`24110327`)

### 2.1. Thiết kế script tạo 3 CloudWatch Alarms (`infra/setup-cloudwatch-alarms.sh`) & 3 EventBridge Event Patterns (`infra/eventbridge-rules/`)

**AI TOOL:** Google Gemini 4 Hydrogen

**PROMPT**

> Dựa theo requirement, rubric và kế hoạch Tuần 2, viết script `infra/setup-cloudwatch-alarms.sh` định nghĩa đủ 3 CloudWatch Alarms (`alarm-nginx-down`, `alarm-high-disk`, `alarm-high-cpu`) gắn `--alarm-actions` về SNS Topic `remediation-alerts`, đủ Tag `Project` và `Owner`; đồng thời viết 3 file EventBridge Event Pattern JSON trong `infra/eventbridge-rules/` kèm hướng dẫn Target Input.

**AI TẠO RA**

- Script `infra/setup-cloudwatch-alarms.sh` tự lấy `ACCOUNT_ID` qua `aws sts get-caller-identity`, ghép `SNS_TOPIC_ARN` và tạo 3 Alarm dùng chung 1 Dimension `Name=InstanceId,Value=${INSTANCE_ID}` (khớp cấu hình `aggregation_dimensions: [["InstanceId"]]` của CloudWatch Agent):
  - `alarm-nginx-down` (`CWAgent` / `procstat_lookup_pid_count < 1`, `1/1` phút, `--treat-missing-data breaching` để tránh kẹt `INSUFFICIENT_DATA` khi `nginx` dừng).
  - `alarm-high-disk` (`CWAgent` / `disk_used_percent > 80`, `1/1` phút, `notBreaching`).
  - `alarm-high-cpu` (`AWS/EC2` / `CPUUtilization > 80`, `2/2` phút, `notBreaching` để tránh reboot nhầm khi CPU tăng đột biến ngắn).
- 3 file Event Pattern JSON chuẩn (`rule-alarm-nginx-down.json`, `rule-alarm-high-disk.json`, `rule-alarm-high-cpu.json`) và `infra/eventbridge-rules/README.md` ghi rõ quy tắc EventBridge → SSM Automation (dùng `Use existing role → LabRole`, bọc tham số Constant JSON dạng mảng chuỗi `["..."]`, và tách riêng input của `reboot-ec2` không truyền `OutputS3BucketName`).

```json
{
  "source": ["aws.cloudwatch"],
  "detail-type": ["CloudWatch Alarm State Change"],
  "detail": {
    "alarmName": ["alarm-high-cpu"],
    "state": { "value": ["ALARM"] }
  }
}
```

**SV ĐÃ SỬA/KIỂM CHỨNG**

- Rút gọn bỏ các đoạn xử lý phức tạp không cần thiết trong bản nháp đầu của `infra/setup-cloudwatch-alarms.sh` để hiểu và giải thích được từng tham số CLI (`commit 4649ca1`).
- Tự upload và chạy `infra/setup-cloudwatch-alarms.sh i-07a2c43d44bb7c044` trên **AWS CloudShell (Lab `452263576120`, `us-east-1`)**: quan sát trực tiếp `alarm-nginx-down` tự chuyển `INSUFFICIENT_DATA → ALARM` và gửi email sau 1 phút do `TreatMissingData=breaching` (vì EC2 test đã Terminate không còn gửi metric), trong khi `alarm-high-disk` và `alarm-high-cpu` (`notBreaching`) không báo động giả.
- Chạy `aws cloudwatch set-alarm-state --alarm-name alarm-high-cpu --state-value ALARM` xác nhận nhận email Direct Alarm Alert (`evidence/week2/sv2-w2-04-alarm-test-state.png`, `sv2-w2-05-sv2-sns-e2e-inbox.png`), sau đó chạy `aws cloudwatch delete-alarms` xóa sạch 3 alarm test trên Lab `452263576120`.

---

### 2.2. Viết Runbook #3 (`runbooks/reboot-ec2.yaml`) & 3 script giả lập sự cố có chốt an toàn (`test-scripts/simulate-*.sh`)

**AI TOOL:** Google Gemini 4 Hydrogen

**PROMPT**

> Viết SSM Automation Runbook `runbooks/reboot-ec2.yaml` (`schemaVersion: "0.3"`) dùng `aws:executeAwsApi` gọi `ec2:RebootInstances` và gửi kết quả qua SNS (`isEnd: true`), đồng thời viết 3 script giả lập sự cố (`simulate-dead-service.sh`, `simulate-full-disk.sh` có chốt an toàn `<= 92%`, `simulate-high-cpu.sh` chạy 240s kèm fallback nếu chưa cài `stress-ng`).

**AI TẠO RA**

- File `runbooks/reboot-ec2.yaml` gồm 3 bước đồng bộ format với 2 runbook của Hữu Huynh: `RebootEC2Instance` (`aws:executeAwsApi` → `ec2:RebootInstances`, bỏ qua tầng OS để vẫn reboot được khi CPU 100%), `NotifySuccess` (`isEnd: true`) và `NotifyFailure` (`isEnd: true`).
- 3 script trong `test-scripts/`:
  - `simulate-dead-service.sh`: in timestamp UTC, dừng `nginx` và in trạng thái tiến trình.
  - `simulate-full-disk.sh`: dùng `df -Pm /` tính đúng dung lượng `fallocate` đẩy `/` lên ~`86%` kèm chốt an toàn `<= 92%`; kiểm tra `df -T /tmp` vì trên Amazon Linux 2023 `/tmp` mặc định là `tmpfs` (nằm trên RAM), tự động chuyển sang tạo `/var/log/test-fill-disk.log` (khớp mẫu xóa `/var/log/test-fill-*.log` trong `clean-disk.yaml`).
  - `simulate-high-cpu.sh`: tạo tải trên toàn bộ `nproc` vCPU trong 240 giây bằng `stress-ng`, tự fallback sang `yes > /dev/null &` kèm `trap cleanup EXIT INT TERM` nếu chưa cài `stress-ng`.

**SV ĐÃ SỬA/KIỂM CHỨNG**

- Tự tạo SSM Automation Document `reboot-ec2` trên **AWS Systems Manager (Lab `452263576120`)**, kiểm tra sơ đồ luồng `Start → RebootEC2Instance → NotifySuccess / NotifyFailure → End` trên Design view và gắn đủ 2 Tag `Project`, `Owner`.
- Tự launch EC2 test `auto-remediation-test-sv2` (`i-07a2c43d44bb7c044`, `t3.micro`, chọn Security Group `default` không mở SSH 22), chạy Execute thủ công bằng `LabRole` đạt **`Success`** trong ~1 giây (`12:04:59 → 12:05:00`), kiểm tra cả 2 hộp thư đều nhận được email `[SUCCESS]`, đối chiếu khớp `StartAutomationExecution` & `RebootInstances` trên **CloudTrail Event History** rồi **Terminate** EC2 test ngay sau đó (`sv2-w2-01` đến `sv2-w2-03`, commit `f7e2497`).
- Commit & bàn giao 3 script `test-scripts/` (`commit 3091d3f`) để Hữu Huynh chạy kiểm thử E2E tự động cả 3 kịch bản thành công trên Lab `381492048733` (`restart-service` 5.66s, `clean-disk` 3.98s giảm dung lượng từ ~86% về ~24%, `reboot-ec2` 1.14s) và tổng hợp bảng kết quả tại `docs/week2-test-results.md`.

---
