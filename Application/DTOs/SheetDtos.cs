using System;
using System.Collections.Generic;

namespace Application.DTOs
{

    /// <summary>
    /// Request khởi tạo một bảng tính trống mới ban đầu
    /// </summary>
    public class CreateSheetRequest
    {
        public string Name { get; set; } = string.Empty;
    }

    /// <summary>
    /// Gói Request tối thượng: Hợp nhất toàn bộ cấu trúc Cột và Hàng 
    /// từ Frontend đẩy xuống Database để đồng bộ hàng loạt khi nhấn nút [Lưu]
    /// </summary>
    public class SaveSheetRequest
    {
        public List<ColumnBulkInput> Columns { get; set; } = new();
        public List<RowBulkInput> Rows { get; set; } = new();
    }

    /// <summary>
    /// Đối tượng cấu trúc cột phục vụ cho việc đồng bộ hàng loạt
    /// </summary>
    public class ColumnBulkInput
    {
        public string ColKey { get; set; } = string.Empty;
        public string DisplayName { get; set; } = string.Empty;
        public string DataType { get; set; } = string.Empty; // text | number | date | bool
        public int Position { get; set; }
        public string? ConfigJson { get; set; } // Cấu hình style, độ rộng của cột dạng JSON chuỗi
    }

    /// <summary>
    /// Đối tượng dòng dữ liệu phục vụ cho việc đồng bộ hàng loạt
    /// </summary>
    public class RowBulkInput
    {
        public long RowIndex { get; set; } // Số thứ tự dòng làm điểm neo chính xác giữa FE và DB

        /// <summary>
        /// Nhận trực tiếp đối tượng JSON động từ Frontend quăng xuống.
        /// Ví dụ: { "col_1": "Alice", "col_2": 2500 }
        /// </summary>
        public object DataJson { get; set; } = null!;
    }

    /// <summary>
    /// Request hỗ trợ bộ lọc/tìm kiếm dữ liệu sâu từ thuộc tính JSON tại Server
    /// </summary>
    public class FilterRowsRequest
    {
        public Guid SheetId { get; set; }
        public string ColKey { get; set; } = string.Empty;
        public string? Value { get; set; }
        public int PageNumber { get; set; } = 1;
        public int PageSize { get; set; } = 50;
    }


    /* =========================================================
       2) RESPONSE DTOS / DATA LAYOUT (Trả dữ liệu sạch về cho Client)
       ========================================================= */

    /// <summary>
    /// DTO đại diện cho cấu trúc dữ liệu của một Cột trả về giao diện
    /// </summary>
    public class SheetColumnDto
    {
        public Guid ColumnId { get; set; }
        public Guid SheetId { get; set; }
        public string ColKey { get; set; } = string.Empty;
        public string DisplayName { get; set; } = string.Empty;
        public string DataType { get; set; } = string.Empty;
        public int Position { get; set; }
        public string? ConfigJson { get; set; }
        public DateTime CreatedAt { get; set; }
        public DateTime UpdatedAt { get; set; }
    }

    /// <summary>
    /// DTO đại diện cho dữ liệu của một Hàng kèm metadata trả về giao diện
    /// </summary>
    public class SheetRowDto
    {
        public Guid RowId { get; set; }
        public Guid SheetId { get; set; }
        public long RowIndex { get; set; }
        public string DataJson { get; set; } = string.Empty; // Chuỗi JSON thuần lưu trong DB
        public int Version { get; set; } // Số phiên bản của dòng để theo dõi lịch sử/đụng độ dữ liệu
        public DateTime CreatedAt { get; set; }
        public DateTime UpdatedAt { get; set; }
        public int TotalCount { get; set; } // Hỗ trợ hiển thị tổng số dòng phục vụ phân trang ở FE
    }
}