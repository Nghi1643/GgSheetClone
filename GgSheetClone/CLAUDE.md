# GgSheetClone - AI Agent Instructions

## PART 0: PROJECT SCOPE & RESPONSIBILITIES (FEATURES)
**AI chỉ tập trung vào các tính năng sau dựa trên cấu trúc Stored Procedures đã có. Không tự ý thêm tính năng ngoài phạm vi.**

- **1. Quản lý Bảng tính (Sheet Management):**
  - Tạo bảng tính mới (Yêu cầu có tên bảng tính).
- **2. Quản lý Cột (Column Management):**
  - Thêm định nghĩa cột mới (Bắt buộc: `ColKey`, `DisplayName`, `DataType` (chỉ nhận: text, number, date, bool), `Position`).
  - Lấy danh sách cột của một Sheet (Sắp xếp theo thứ tự `Position` để render header).
- **3. Quản lý Dữ liệu Dòng (Row Data - JSON):**
  - **Load dữ liệu:** Lấy danh sách dòng kết hợp **Phân trang** (`PageNumber`, `PageSize`) và trả về tổng số dòng (`TotalCount`).
  - **Lưu/Cập nhật (Upsert):** Thêm mới hoặc cập nhật dòng dựa trên `RowId` hoặc `RowIndex`. Dữ liệu lưới phải được validate chuẩn JSON trước khi lưu. Hỗ trợ Optimistic Concurrency (`ExpectedVersion`) để tránh ghi đè dữ liệu.
  - **Xóa dòng:** Cho phép xóa theo ID dòng (`RowId`) hoặc vị trí dòng (`RowIndex`).
- **4. Tìm kiếm & Lọc (Filtering):**
  - Lọc các dòng dữ liệu dựa trên giá trị của một cột cụ thể (Truy vấn sâu vào key JSON `ColKey`), có hỗ trợ phân trang.
- **Phân tách trách nhiệm (Architecture Boundaries):**
  - **Frontend (jQuery + View):** Render lưới động từ danh sách cột và JSON dòng, xử lý phân trang UI, gọi AJAX.
  - **Backend (API):** Hứng DTO, map dữ liệu, gọi Dapper thực thi SP, kiểm soát lỗi và trả về JSON chuẩn.

---

## PART 1: PROJECT CONTEXT & CONSTRAINTS
**Đọc kỹ phần này trước khi viết bất kỳ dòng code nào.**

- **Project:** GgSheetClone.
- **Tech Stack:** ASP.NET Core MVC & Web API (.NET 8), jQuery, AJAX, SQL Server.
- **Architecture:** Clean Architecture 
  - `Domain`: Độc lập 100%, chứa Entity (`Sheet`, `SheetColumn`, `SheetRow`).
  - `Application`: Chỉ tham chiếu `Domain`. Chứa Interface (`ISheetRepository`) và DTOs.
  - `Persistence`: Tham chiếu `Application` & `Domain`. Nơi DUY NHẤT chứa code Dapper và mở SqlConnection.
  - `Web Layer`: Tham chiếu `Application` & `Persistence`.
- **Backend Controller Rule:**
  1. MVC Controllers: Chỉ chứa Action `Index()` trả về `View()`.
  2. API Controllers: Dùng `[ApiController]`, trả về JSON.
- **ORM Rule:** TUYỆT ĐỐI KHÔNG dùng Entity Framework. Bắt buộc dùng **Dapper** (async/await).
- **Database Rule:** - Dữ liệu lưới lưu tại cột `DataJson` (bảng `dbo.SheetRows`).
  - Định dạng JSON phải theo `ColKey`: `{"col_1": "Giá trị", "col_2": 123}`.
  - Bắt buộc dùng Stored Procedures với tiền tố `sp_Sheet_`.

---

## PART 2: PROJECT STRUCTURE & DEPENDENCY FLOW
**Duy trì chính xác cây thư mục và luồng phụ thuộc này:**

```text
GgSheetClone/
├── 1. Domain/                  # Chứa thực thể cốt lõi, Pure C# 100% (No Dependencies)
├── 2. Application/             # Logic nghiệp vụ, Interfaces, DTOs (Chỉ using Domain)
├── 3. Persistence/             # Hiện thực hóa Data Access, Dapper, SQL (Using Domain & Application)
└── 4. WebLayer (GgSheetClone)/ # MVC & Web API, js, css, appsettings.json
PART 3: BEHAVIORAL GUIDELINES (Karpathy Rules)
Bias toward caution over speed.

Think Before Coding: Nêu rõ giả định. Nếu không chắc chắn, HỎI.

Simplicity First: Không thêm tính năng suy diễn. Senior engineer nhìn vào phải thấy code tối giản.

Surgical Changes: Chỉ sửa đúng chỗ cần sửa. Không refactor code xung quanh.

Goal-Driven Execution: Chia nhỏ kế hoạch thành các bước có thể kiểm chứng (Verify).

PART 4: DEVELOPMENT WORKFLOW (ORDER OF EXECUTION)
Bắt buộc tuân thủ luồng công việc sau đây từ dưới lên trên. Không được làm bước tiếp theo nếu bước trước đó chưa hoàn thiện và chạy test thành công:

Bước 1 (Database): Thiết kế bảng và Stored Procedures. (Đã xong)

Bước 2 (Core): Định nghĩa Entity, DTOs, và Interface. (Đã xong)

Bước 3 (Data Access): Triển khai Dapper Repository gọi trực tiếp các SPs (sp_Sheet_*).

Bước 4 (API Layer): Viết các API Controllers để phơi bày toàn bộ chức năng của Repository. Yêu cầu test 100% các API bằng Swagger UI đảm bảo JSON vào/ra chuẩn xác.

Bước 5 (UI/View - BƯỚC CUỐI CÙNG): CHỈ KHI toàn bộ API đã hoạt động hoàn hảo, mới bắt đầu thiết kế file .cshtml và viết code jQuery/AJAX để render lưới. Không viết UI khi API chưa xong.

PART 5: TODO & STATUS TRACKER
(Cập nhật trạng thái sau mỗi phiên làm việc)

Phase 1: Database & Foundation (DONE)
[x] Thiết kế DB & Stored Procedures (Đã hoàn thiện).

Phase 2: Domain & Application Layer (DONE)
[x] Định nghĩa Class C# (Sheets, SheetColumns, SheetRows) tại Domain.

[x] Tạo DTOs (Data Transfer Objects) cho API.

[x] Tạo Interface ISheetRepository tại tầng Application.

Phase 3: Persistence Layer (Dapper)
[x] Cấu hình ConnectionString & DapperContext.

[ ] Implement SheetRepository gọi các SP sp_Sheet_*.

Phase 4: Web Layer (Controllers & API)
[ ] Xây dựng SheetController (API).

[ ] Test Swagger tất cả các Endpoint.

Phase 5: UI & Integration (jQuery)
[ ] Tạo Controller MVC trả về View.

[ ] Thiết kế giao diện theo DESIGN.md và SKILL.md.

[ ] Viết jQuery AJAX kết nối Grid với API.

[ ] Test luồng thực tế (End-to-End).