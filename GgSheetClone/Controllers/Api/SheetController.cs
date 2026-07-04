using System;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Mvc;
using System.Text.Json;
using Application.DTOs;
using Application.Interfaces;

namespace GgSheetClone.Controllers.Api
{
    [ApiController]
    [Route("api/[controller]")]
    public class SheetController : ControllerBase
    {
        private readonly ISheetRepository _sheetRepository;

        public SheetController(ISheetRepository sheetRepository)
        {
            _sheetRepository = sheetRepository;
        }

        [HttpPost("create")] // POST: api/sheet/create
        public async Task<IActionResult> CreateSheet([FromBody] CreateSheetRequest request)
        {
            if (string.IsNullOrWhiteSpace(request.Name))
                return BadRequest("Sheet name is required.");
            var sheetId = await _sheetRepository.CreateSheetAsync(request);
            return Ok(new { sheetId });
        }

        [HttpPost("columns/add")] // POST: api/sheet/columns/add
        public async Task<IActionResult> AddColumn([FromBody] AddColumnRequest request)
        {
            if (request.SheetId == Guid.Empty || string.IsNullOrWhiteSpace(request.ColKey) || string.IsNullOrWhiteSpace(request.DisplayName))
                return BadRequest("SheetId, ColKey and DisplayName are required.");

            var columnId = await _sheetRepository.AddColumnAsync(request);
            return Ok(new { columnId });
        }

        [HttpGet("columns/{sheetId}")] // GET: api/sheet/columns/{sheetId}
        public async Task<IActionResult> GetColumns(Guid sheetId)
        {
            var columns = await _sheetRepository.GetSheetColumnsAsync(sheetId);
            return Ok(columns);
        }

        [HttpGet("rows/{sheetId}")] // GET: api/sheet/rows/{sheetId}?pageNumber=1&pageSize=50
        public async Task<IActionResult> GetRows(Guid sheetId, int pageNumber = 1, int pageSize = 50)
        {
            var rows = await _sheetRepository.GetSheetRowsAsync(sheetId, pageNumber, pageSize);
            return Ok(rows);
        }

        [HttpPost("rows/upsert")] // POST: api/sheet/rows/upsert
        public async Task<IActionResult> UpsertRow([FromBody] UpsertRowRequest request)
        {
            if (request.SheetId == Guid.Empty || string.IsNullOrWhiteSpace(request.DataJson))
                return BadRequest("SheetId and DataJson are required.");

            // Validate JSON
            try
            {
                JsonDocument.Parse(request.DataJson);
            }
            catch (JsonException)
            {
                return BadRequest("DataJson must be valid JSON.");
            }

            var rowId = await _sheetRepository.UpsertRowAsync(request);
            return Ok(new { rowId });
        }

        [HttpDelete("rows/delete")] // DELETE: api/sheet/rows/delete
        public async Task<IActionResult> DeleteRow([FromBody] DeleteRowRequest request)
        {
            if (request.SheetId == Guid.Empty || (request.RowId == null && request.RowIndex == null))
                return BadRequest("SheetId and either RowId or RowIndex are required.");

            var ok = await _sheetRepository.DeleteRowAsync(request);
            if (!ok) return NotFound();
            return NoContent();
        }

        [HttpGet("rows/filter/{sheetId}")] // GET: api/sheet/rows/filter/{sheetId}?colKey=col_1&value=abc&pageNumber=1&pageSize=50
        public async Task<IActionResult> FilterRows(Guid sheetId, [FromQuery] string colKey, [FromQuery] string? value, [FromQuery] int pageNumber = 1, [FromQuery] int pageSize = 50)
        {
            if (sheetId == Guid.Empty || string.IsNullOrWhiteSpace(colKey))
                return BadRequest("SheetId and colKey are required.");

            var req = new FilterRowsRequest
            {
                SheetId = sheetId,
                ColKey = colKey,
                Value = value,
                PageNumber = pageNumber,
                PageSize = pageSize
            };

            var (rows, total) = await _sheetRepository.FilterRowsAsync(req);
            return Ok(new { rows, totalCount = total });
        }
    }
}
