using System;

namespace Domain.Entities
{
    public class SheetColumn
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
}