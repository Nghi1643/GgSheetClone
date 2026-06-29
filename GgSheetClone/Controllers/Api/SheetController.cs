using System;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Mvc;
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
    }
}
