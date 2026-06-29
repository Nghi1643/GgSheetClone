# GgSheetClone - AI Agent Instructions

## PART 0: PROJECT SCOPE & RESPONSIBILITIES
**AI chỉ tập trung vào các tính năng sau. Không tự ý thêm tính năng ngoài phạm vi.**

- **Core Scope:** Tạo/xóa sheet, thêm cột, nhập liệu vào lưới (grid), lưu trạng thái lưới xuống database.
- **Tính năng UI:** Render lưới từ dữ liệu JSON, hỗ trợ định dạng cơ bản.
- **Phân tách trách nhiệm:** - Frontend (jQuery + View): Xử lý tương tác, render lưới, gọi AJAX.
  - Backend (API): Chuyển đổi dữ liệu, gọi Stored Procedures, quản lý JSON.

---

## PART 1: PROJECT CONTEXT & CONSTRAINTS
**Đọc kỹ phần này trước khi viết bất kỳ dòng code nào.**

- **Project:** GgSheetClone.
- **Tech Stack:** ASP.NET Core MVC & Web API (.NET 8), jQuery, AJAX, SQL Server.
- **Architecture:** Clean Architecture (Domain -> Application -> Persistence -> Web Layer).
- **Backend Controller Rule:**
  1. MVC Controllers: Chỉ chứa Action `Index()` trả về `View()`.
  2. API Controllers: Dùng `[ApiController]`, trả về JSON.
- **ORM Rule:** TUYỆT ĐỐI KHÔNG dùng Entity Framework. Bắt buộc dùng **Dapper** (async/await).
- **Database Rule:** Trạng thái lưới lưu dạng JSON (`DataJson`) trong `SheetRows` (bảng `SheetData`). Dùng SP tiền tố `sp_Sheet_`.

---

## PART 2: BEHAVIORAL GUIDELINES (Karpathy Rules)
*Bias toward caution over speed.*

1. **Think Before Coding:** Nêu rõ giả định. Nếu không chắc chắn, HỎI.
2. **Simplicity First:** Không thêm tính năng suy diễn. Senior engineer nhìn vào phải thấy code tối giản.
3. **Surgical Changes:** Chỉ sửa đúng chỗ cần sửa. Không refactor code xung quanh.
4. **Goal-Driven Execution:** Chia nhỏ kế hoạch thành các bước có thể kiểm chứng (Verify).

---

## PART 3: TODO & STATUS TRACKER
*(Cập nhật trạng thái sau mỗi phiên làm việc)*

### Phase 1: Database & Foundation (DONE)
- [x] Thiết kế DB & Stored Procedures (Đã hoàn thiện).

### Phase 2: Domain & Application Layer
- [x] Định nghĩa Class C# (Sheets, SheetColumns, SheetRows) tại `Domain`.
- [x] Tạo DTOs (Data Transfer Objects) cho API.
- [x] Tạo Interface `ISheetRepository` tại tầng `Application`.

### Phase 3: Persistence Layer (Dapper)
- [ ] Cấu hình ConnectionString & Dapper.
- [ ] Implement `SheetRepository` gọi các SP `sp_Sheet_*`.

### Phase 4: Web Layer (Controllers & jQuery)
- [ ] Tạo Controller MVC & API.
- [ ] Viết jQuery AJAX để Load/Save dữ liệu lưới.
- [ ] thiết kế giao diện theo DESIGN.md và SKILL.md 
### Phase 5: Integration
- [ ] Test luồng thực tế.