# Nhật ký sử dụng AI (AI Usage Declaration) - Tuần 4

- **Đề tài:** Automated Incident Remediation with CloudWatch Alarm & SSM Automation
- **Sinh viên thực hiện:**
  - **SV1:** Nguyễn Hữu Huynh (`24110021`)
  - **SV2:** Lê Thị Hồng Thảo (`24110327`)

---

## Phần 1: Sinh viên 1 - Nguyễn Hữu Huynh (`24110021`)

### 1.1. Phân tích AWS Cost Explorer & tổng hợp báo cáo chi phí ([docs/cost-optimization-report.md](cost-optimization-report.md))

**AI TOOL:** ChatGPT

**PROMPT**

> Tại sao tôi vào Cost Explorer hiển thị `-$0.00` dù thanh budget Lab báo `~$1.4`.

**AI TẠO RA**

Trường hợp này khá thường gặp khi sử dụng AWS Academy Learner Lab. Nguyên nhân có thể là Cost Explorer đang hiển thị sai loại Charge Type so với khoản usage mà Learner Lab đang theo dõi.

**Cách khắc phục:**

Trong AWS Console:

1. Mở Billing and Cost Management → Cost Explorer.
2. Chọn khoảng thời gian This month hoặc Custom.
3. Tại mục Filters, chọn More filters.
4. Tìm Charge type.
5. Chọn duy nhất Usage.
6. Nhấn Apply filters.

**SV ĐÃ SỬA/KIỂM CHỨNG**

- Tự thao tác trên AWS Console Lab `381492048733`, chụp toàn màn hình 2 ảnh minh chứng (`sv1-w4-cost-by-service.png`, `sv1-w4-cost-by-tag.png`).

---

## Phần 2: Sinh viên 2 - Lê Thị Hồng Thảo (`24110327`)

- **AI TOOL:** `No AI used`
