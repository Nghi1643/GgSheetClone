using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using Application.DTOs;

namespace Application.Interfaces
{
    public interface ISheetRepository
    {
        Task<Guid> CreateSheetAsync(CreateSheetRequest request);
        Task<IEnumerable<SheetColumnDto>> GetSheetColumnsAsync(Guid sheetId);
        Task<IEnumerable<SheetRowDto>> GetSheetRowsAsync(Guid sheetId, int pageNumber = 1, int pageSize = 50);
        // Các ph??ng th?c khác s? b? sung sau theo ph?m vi MVP
    }
}