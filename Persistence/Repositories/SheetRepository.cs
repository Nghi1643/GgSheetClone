using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using System.Data;
using Dapper;
using Application.DTOs;
using Application.Interfaces;
using Persistence.Dapper;

namespace Persistence.Repositories
{
    public class SheetRepository : ISheetRepository
    {
        private readonly DapperContext _context;

        public SheetRepository(DapperContext context)
        {
            _context = context;
        }

        public async Task<Guid> CreateSheetAsync(CreateSheetRequest request)
        {
            using var connection = _context.CreateConnection();
            var result = await connection.QueryFirstOrDefaultAsync<dynamic>(
                "sp_Sheet_Create",
                new { Name = request.Name },
                commandType: CommandType.StoredProcedure
            );
            return result != null ? (Guid)result.SheetId : Guid.Empty;
        }

        public async Task<IEnumerable<SheetColumnDto>> GetSheetColumnsAsync(Guid sheetId)
        {
            using var connection = _context.CreateConnection();
            var result = await connection.QueryAsync<SheetColumnDto>(
                "sp_Sheet_GetColumns",
                new { SheetId = sheetId },
                commandType: CommandType.StoredProcedure
            );
            return result;
        }

        public async Task<IEnumerable<SheetRowDto>> GetSheetRowsAsync(Guid sheetId, int pageNumber = 1, int pageSize = 50)
        {
            using var connection = _context.CreateConnection();
            var result = await connection.QueryAsync<SheetRowDto>(
                "sp_Sheet_GetRows",
                new { SheetId = sheetId, PageNumber = pageNumber, PageSize = pageSize },
                commandType: CommandType.StoredProcedure
            );
            return result;
        }
    }
}
