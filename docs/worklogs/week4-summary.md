# WEEKLY WORKLOG - TUẦN 4 (TỔNG HỢP NHÓM)

> **Môn học:** Cloud Computing (Đợt 2 - HK1 2026-2027)  
> **Đề tài:** Automated Incident Remediation with CloudWatch Alarm & SSM Automation *(Monitoring & Operations)*  
> **Giảng viên hướng dẫn:** Huỳnh Xuân Phụng  
> **Tuần thực hiện:** Tuần 4 (`26/12/2026` đến `29/12/2026`)  
> **Thành viên nhóm:**
> - **SV1:** Nguyễn Hữu Huynh - `24110021` *(AWS Learner Lab: `381492048733`, Region: `us-east-1` – Overall E2E IaC, Security bổ sung, Cost/Cleanup Lab 1, Báo cáo Chương 3–4–5.5–6.1–7, Demo live & nộp bài)*
> - **SV2:** Lê Thị Hồng Thảo - `24110327` *(AWS Learner Lab: `452263576120`, Region: `us-east-1` – Cost/Cleanup Lab 2, `architecture.pdf`, Phân tích MTTD/MTTR, Báo cáo Chương 1–2–5–6.2–8–9, AI Usage tổng hợp & Worklog/README)*

---

## 1. Chi tiết công việc thực hiện (Appendix A)

### 1.1. Công việc làm chung (Cả nhóm)

| Date | Student | Task performed | Hours | AWS services / resources | Evidence (link / file) | Problems & how solved |
| :--- | :--- | :--- | :---: | :--- | :--- | :--- |
| 26/12/2026 | Nguyễn Hữu Huynh (`24110021`) | *(SV1 cập nhật chi tiết công việc họp nhóm Tuần 4)* | 1.5 | AWS Learner Lab, GitHub | Kế hoạch Tuần 4 | *(SV1 bổ sung)* |
| 26/12/2026 | Lê Thị Hồng Thảo (`24110327`) | Đọc chỉ đạo Tuần 4 của GVHD; họp nhóm cùng Hữu Huynh chốt dàn ý Báo cáo cuối kỳ 9 chương chuẩn HCM-UTE và kịch bản phân vai Video Demo ≤ 10 phút | 1.5 | AWS Learner Lab, GitHub | Kế hoạch Tuần 4, dàn ý Báo cáo 9 chương | Thống nhất dùng 1 file Word nộp chung (`Final_Report_24110021_24110327.docx`) giữ đúng giới hạn 15–30 trang của Rubric |
| **Subtotal** | **Cả nhóm** | **Tổng giờ việc làm chung** | **3.0** | *(1.5h/SV)* | | |

---

### 1.2. Công việc làm riêng - SV1: Nguyễn Hữu Huynh (`24110021`)

*(SV1 tự điền từ `docs/worklogs/week4-sv1.md` sau khi hoàn thành Overall E2E, Cost/Cleanup Lab 1, Chương 3–4–5.5–6.1–7 và Video Demo)*

| Date | Task performed | Hours | AWS services / resources | Evidence (link / file) | Problems & how solved |
| :--- | :--- | :---: | :--- | :--- | :--- |
| | *(SV1 bổ sung)* | 8.0 | | | |
| **Subtotal** | **Tổng giờ việc làm riêng SV1** *(+ 1.5h việc chung = **9.5h** dự kiến)* | **8.0** | | | |

---

### 1.3. Công việc làm riêng - SV2: Lê Thị Hồng Thảo (`24110327`)

*(Chi tiết xem tại [week4-sv2.md](week4-sv2.md); đồng bộ các commit: `6061ac1`, `3e5fd6e`)*

| Date | Task performed | Hours | AWS services / resources | Evidence (link / file) | Problems & how solved |
| :--- | :--- | :---: | :--- | :--- | :--- |
| 29/12/2026 | Kiểm tra Cost Explorer (`$0.04` tháng 12/2026, `$0.00`/ngày từ `24/12–29/12`) và CloudShell cleanup (`0` stacks/EC2/EBS/S3) trên Lab `452263576120`; xuất `docs/diagram/architecture.pdf`; viết `docs/week4-final-test-analysis.md` | 2.0 | AWS Cost Explorer, CloudShell, CloudFormation, EC2, EBS, S3, Draw.io | `evidence/cost-cleanup/sv2-w4-cost-lab2.png`, `sv2-w4-cleanup-verify.png`, `docs/diagram/architecture.pdf`, `docs/week4-final-test-analysis.md`, commit `6061ac1` | Chỉnh Date Range Cost Explorer sang `2026-12-01`–`2026-12-29` (`Daily`) để hiển thị chính xác chi phí tháng 12 và chuỗi ngày `$0.00` sau cleanup |
| 29/12/2026 | Tổng hợp `docs/ai-usage-consolidated.md` (Appendix B 4 tuần + bảng đóng góp 76.0h); biên tập Báo cáo cuối kỳ `docs/report/Final_Report_24110021_24110327.docx` chuẩn HCM-UTE (bìa khung + logo, Mục lục & Danh mục hình ảnh/bảng tự động Ctrl+Click, font 13pt đen giãn dòng 1.5, đánh số từ Chương 1 = `1`, hoàn thiện Chương 1, 2, 5, 6.2, 8, 9) | 3.0 | Microsoft Word, GitHub | `docs/ai-usage-consolidated.md`, `docs/report/Final_Report_24110021_24110327.docx`, commit `3e5fd6e` | Thiết lập section break trước Chương 1 để ẩn số trang bìa/mục lục và cập nhật tự động toàn bộ số trang bằng Word; rút gọn nội dung cô đọng chừa đủ trang cho SV1 điền đúng khung 15–30 trang |
| 29/12/2026 | Chuẩn bị kịch bản thuyết minh chi tiết phần SV2 cho Video Demo ≤ 10 phút và rà soát kiến thức chéo chuẩn bị Authorship Check | 1.5 | AWS Console, GitHub | Kịch bản thuyết minh Demo phần SV2 | Phân bố mốc thời gian rõ ràng để tổng video đạt 7–9 phút với sự tham gia của cả 2 SV |
| 29/12/2026 | Hoàn thiện `docs/worklogs/week4-sv2.md`, `docs/ai-usage-week4.md` (phần SV2), `docs/worklogs/week4-summary.md`, cập nhật `README.md` bản tổng kết 4 tuần và rà soát Pre-Submission Checklist phần SV2 | 1.5 | GitHub, Markdown | `docs/worklogs/week4-sv2.md`, `docs/ai-usage-week4.md`, `docs/worklogs/week4-summary.md`, `README.md` | Kiểm tra khớp toàn bộ commit hash, link ảnh minh chứng và đường dẫn tài liệu trong `README.md` trước khi bàn giao SV1 nộp bài |
| **Subtotal** | **Tổng giờ việc làm riêng SV2** *(+ 1.5h việc chung = **9.5h**)* | **8.0** | | | |

---

## 2. Tổng kết số giờ 4 tuần & Danh mục sản phẩm cuối kỳ

### 2.1. Tổng hợp giờ làm Tuần 4 và cả 4 tuần

| Sinh viên | Tuần 1 | Tuần 2 | Tuần 3 | Tuần 4 | Tổng 4 tuần | Yêu cầu (>= 32.0h/SV) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Nguyễn Hữu Huynh** (`24110021` - SV1) | 9.0 | 10.0 | 10.0 | 9.5 *(dự kiến)* | **38.5** | Đạt |
| **Lê Thị Hồng Thảo** (`24110327` - SV2) | 9.0 | 9.5 | 9.5 | 9.5 | **37.5** | Đạt |
| **Tổng cả nhóm** | **18.0** | **19.5** | **19.5** | **19.0** | **76.0** | **Đạt (>= 64.0h)** |

### 2.2. Danh mục sản phẩm bàn giao Tuần 4 (phần SV2 đã hoàn thành)

- **Phân tích kiểm thử tổng hợp (MTTD/MTTR & 5 chủ đề kỹ thuật):** `docs/week4-final-test-analysis.md` (`6061ac1`).
- **Sơ đồ kiến trúc (PNG + PDF):** `docs/diagram/architecture.png`, `docs/diagram/architecture.pdf` (`6061ac1`).
- **Chi phí & Dọn dẹp Lab 2 (`452263576120`):** `evidence/cost-cleanup/sv2-w4-cost-lab2.png` (`$0.04`), `evidence/cost-cleanup/sv2-w4-cleanup-verify.png` (`0` tài nguyên) (`6061ac1`).
- **Báo cáo cuối kỳ (bản Word chung chuẩn HCM-UTE, đã hoàn thiện Chương 1, 2, 5, 6.2, 8, 9):** `docs/report/Final_Report_24110021_24110327.docx` (`3e5fd6e`).
- **Khai báo AI tổng hợp 4 tuần & Tuần 4:** `docs/ai-usage-consolidated.md` (`3e5fd6e`), `docs/ai-usage-week4.md`.
- **Worklog Tuần 4 & README tổng kết:** `docs/worklogs/week4-sv2.md`, `docs/worklogs/week4-summary.md`, `README.md`.

---

## 3. Khai báo sử dụng AI - Tuần 4 (Appendix B)

> Chi tiết sử dụng AI Tuần 4 lưu tại [docs/ai-usage-week4.md](../ai-usage-week4.md) và bản tổng hợp cả 4 tuần lưu tại [docs/ai-usage-consolidated.md](../ai-usage-consolidated.md).
