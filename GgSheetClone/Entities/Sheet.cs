using System;

namespace Domain.Entities
{
    public class Sheet
    {
        public Guid SheetId { get; set; }
        public string Name { get; set; } = string.Empty;
        public DateTime CreatedAt { get; set; }
        public DateTime UpdatedAt { get; set; }
    }
}