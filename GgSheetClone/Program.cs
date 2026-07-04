using Persistence.Dapper;
using Persistence.Repositories;
using Application.Interfaces;

var builder = WebApplication.CreateBuilder(args);


builder.Services.AddControllersWithViews();
// Enable Razor Pages so Pages/Sheets/Index.cshtml is served
builder.Services.AddRazorPages();

// Register DapperContext and SheetRepository
builder.Services.AddSingleton<DapperContext>();
builder.Services.AddScoped<ISheetRepository, SheetRepository>();

// Add Swagger
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();

var app = builder.Build();

// Configure the HTTP request pipeline.
if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI(); // Tự động kích hoạt localhost:xxxx/swagger khi chạy Debug
}
else
{
    app.UseExceptionHandler("/Home/Error");
    app.UseHsts();
}

app.UseHttpsRedirection();
app.UseStaticFiles();

app.UseRouting();
app.UseAuthorization();

app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Home}/{action=Index}/{id?}");

// Map Razor Pages endpoints
app.MapRazorPages();

app.Run();
