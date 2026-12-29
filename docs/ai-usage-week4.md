# Nhật ký sử dụng AI (AI Usage Declaration) - Tuần 4

- **Đề tài:** Automated Incident Remediation with CloudWatch Alarm & SSM Automation
- **Sinh viên thực hiện:**
  - **SV1:** Nguyễn Hữu Huynh (`24110021`)
  - **SV2:** Lê Thị Hồng Thảo (`24110327`)

---

## Phần 1: Sinh viên 1 - Nguyễn Hữu Huynh (`24110021`)

*(SV1 tự điền nội dung sử dụng AI Tuần 4 tại đây)*

---

## Phần 2: Sinh viên 2 - Lê Thị Hồng Thảo (`24110327`)

### 2.1. Tra cứu cú pháp JMESPath `--query` của AWS CLI để kiểm chứng dọn dẹp tài nguyên trên CloudShell (`evidence/cost-cleanup/sv2-w4-cleanup-verify.png`)

**AI TOOL:** Google Gemini

**PROMPT**

> Cho câu lệnh AWS CLI ngắn gọn dùng `--query` lọc kiểm tra cùng lúc CloudFormation stacks, EC2 instances (`running`/`stopped`/`pending`), EBS volumes và S3 buckets thuộc dự án `auto-remediation` ở region `us-east-1` trên CloudShell.

**AI TẠO RA**

- Gợi ý ghép các lệnh `aws cloudformation list-stacks`, `aws ec2 describe-instances`, `aws ec2 describe-volumes` và `aws s3api list-buckets` với bộ lọc JMESPath `contains(Name, 'auto-remediation')` và `--output table`.

```bash
aws cloudformation list-stacks --region us-east-1 \
  --stack-status-filter CREATE_COMPLETE UPDATE_COMPLETE ROLLBACK_COMPLETE \
  --query "StackSummaries[?contains(StackName,'auto-remediation')].{Name:StackName,Status:StackStatus}" --output table
```

**SV ĐÃ SỬA/KIỂM CHỨNG**

- Chạy trực tiếp bộ lệnh kèm `date -u` và `aws sts get-caller-identity` trên CloudShell tài khoản Lab `452263576120` lúc `Tue Dec 29 15:15:11 UTC 2026`, xác nhận kết quả trống (`0` stacks, `0` EC2, `0` EBS, `0` project S3 buckets) và chụp toàn màn hình lưu tại `evidence/cost-cleanup/sv2-w4-cleanup-verify.png`.
- Toàn bộ phần kiểm tra Cost Explorer (`$0.04`), xuất `architecture.pdf`, tổng hợp `week4-final-test-analysis.md`, biên tập Báo cáo cuối kỳ và Worklog Tuần 4 đều do sinh viên tự đối chiếu số liệu thật và hoàn thiện.
