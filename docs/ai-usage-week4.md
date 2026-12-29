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

### 2.1. Hỗ trợ rà soát bố cục báo cáo Word & cú pháp trường Mục lục / Danh mục tự động (`docs/report/Final_Report_24110021_24110327.docx`)

**AI TOOL:** Google Gemini

**PROMPT**

> Hướng dẫn cách thiết lập Mục lục tự động, Danh mục hình ảnh và Danh mục bảng có thể Ctrl+Click trong Microsoft Word (dùng Style `CaptionFigure`, `CaptionTable`), cách ngắt section để đánh số trang bắt đầu từ 1 tại Chương 1 và định dạng Tài liệu tham khảo chuẩn IEEE.

**AI TẠO RA**

- Gợi ý sử dụng trường tự động Word (`TOC \h \z \t "CaptionFigure,1"` và `TOC \h \z \t "CaptionTable,1"`) kèm phím tắt `Ctrl + A` → `F9` để cập nhật lại số trang sau khi chỉnh sửa.
- Gợi ý chèn Section Break (Next Page) trước Chương 1 và tắt footer ở các section trang bìa/mục lục để đánh số trang từ `1` tại Chương 1, cùng cách đặt hanging indent cho danh sách tài liệu tham khảo `[1]`–`[8]`.

```text
TOC \o "1-3" \h \z \u
TOC \h \z \t "CaptionFigure,1"
TOC \h \z \t "CaptionTable,1"
```

**SV ĐÃ SỬA/KIỂM CHỨNG**

- Tự kiểm tra trực tiếp Cost Explorer (`$0.04` tháng 12/2026) và chạy lệnh CloudShell xác nhận `0` tài nguyên trên tài khoản Lab `452263576120`, tự xuất `docs/diagram/architecture.pdf` từ Draw.io.
- Tự đối chiếu 100% số liệu thật từ Tuần 1–4 (`week2-test-results.md`, `week3-test-results.md`, ảnh chụp trong `evidence/week3/` và `evidence/cost-cleanup/`) để biên tập `docs/week4-final-test-analysis.md`, `docs/ai-usage-consolidated.md` và các chương SV2 trong `Final_Report_24110021_24110327.docx`.
- Tự chỉnh sửa trang bìa HCM-UTE, kiểm tra font Times New Roman 13pt màu đen, giãn dòng 1.5, rút gọn nội dung súc tích và kiểm chứng Ctrl+Click + cập nhật số trang trực tiếp trên Microsoft Word.
