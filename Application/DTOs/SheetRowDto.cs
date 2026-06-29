using System;

namespace Application.DTOs
{
    public class SheetRowDto
    {
        public Guid RowId { get; set; }
        public Guid SheetId { get; set; }
        public long RowIndex { get; set; }
        public string DataJson { get; set; } = string.Empty;
        public int Version { get; set; }
        public DateTime CreatedAt { get; set; }
        public DateTime UpdatedAt { get; set; }
    }
}