using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using Application.DTOs;

namespace Application.Interfaces
{
    public interface ISheetRepository
    {
        /* =========================================================
           1) INITIALIZATION (Khởi tạo)
           ========================================================= */

        /// <summary>
        /// Tạo mới một bảng tính trống ban đầu
        /// </summary>
        Task<Guid> CreateSheetAsync(CreateSheetRequest request);

        /* =========================================================
           2) READ OPERATIONS (Đọc cấu trúc & Dữ liệu)
           ========================================================= */

        /// <summary>
        /// Lấy toàn bộ danh sách cấu trúc cột để render Header phía Client
        /// </summary>
        Task<IEnumerable<SheetColumnDto>> GetSheetColumnsAsync(Guid sheetId);

        /// <summary>
        /// Lấy danh sách các hàng dữ liệu (Có phân trang) đổ vào ô lưới
        /// </summary>
        Task<IEnumerable<SheetRowDto>> GetSheetRowsAsync(Guid sheetId, int pageNumber = 1, int pageSize = 50);

        /// <summary>
        /// Bộ lọc tìm kiếm sâu vào thuộc tính dữ liệu JSON từ phía Server
        /// </summary>
        Task<IEnumerable<SheetRowDto>> FilterRowsAsync(FilterRowsRequest request);

        /* =========================================================
           3) BULK SYNC OPTIMIZATION (Đồng bộ hàng loạt tối thượng)
           ========================================================= */

        /// <summary>
        /// Hàm xử lý tối thượng: Đẩy toàn bộ cục JSON của cả Cột và Hàng từ Frontend xuống DB.
        /// Sử dụng cơ chế Transaction để bảo toàn dữ liệu (Cột và Hàng cùng thành công hoặc cùng rollback).
        /// </summary>
        /// <param name="sheetId">ID của bảng tính cần lưu</param>
        /// <param name="columnsJson">Chuỗi JSON danh sách cột cấu trúc lưới</param>
        /// <param name="rowsJson">Chuỗi JSON danh sách dòng dữ liệu ô lưới</param>
        Task SaveFullSheetAsync(Guid sheetId, string columnsJson, string rowsJson);
    }
}