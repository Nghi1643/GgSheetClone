USE GgSheetDemo;
GO

/* =========================================================
   DỌN DẸP CÁC SP CŨ ĐỂ CẬP NHẬT MỚI
   ========================================================= */
IF OBJECT_ID(N'dbo.sp_Sheet_Create', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_Sheet_Create;
IF OBJECT_ID(N'dbo.sp_Sheet_GetColumns', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_Sheet_GetColumns;
IF OBJECT_ID(N'dbo.sp_Sheet_GetRows', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_Sheet_GetRows;
IF OBJECT_ID(N'dbo.sp_Sheet_SaveColumnsBulk', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_Sheet_SaveColumnsBulk;
IF OBJECT_ID(N'dbo.sp_Sheet_SaveBulk', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_Sheet_SaveBulk;
IF OBJECT_ID(N'dbo.sp_Sheet_FilterRows', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_Sheet_FilterRows;
GO

/* =========================================================
   1) sp_Sheet_Create: Khởi tạo Sheet trống mới
   ========================================================= */
CREATE PROCEDURE dbo.sp_Sheet_Create
    @Name NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    IF @Name IS NULL OR LTRIM(RTRIM(@Name)) = N''
    BEGIN
        THROW 50001, N'Sheet name is required.', 1;
    END

    DECLARE @NewSheetId UNIQUEIDENTIFIER = NEWID();

    INSERT INTO dbo.Sheets (SheetId, [Name])
    VALUES (@NewSheetId, LTRIM(RTRIM(@Name)));

    SELECT SheetId, [Name], CreatedAt, UpdatedAt
    FROM dbo.Sheets
    WHERE SheetId = @NewSheetId;
END
GO

/* =========================================================
   2) sp_Sheet_GetColumns: Lấy cấu trúc Cột để render Header lưới
   ========================================================= */
CREATE PROCEDURE dbo.sp_Sheet_GetColumns
    @SheetId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ColumnId, SheetId, ColKey, DisplayName, DataType, [Position], ConfigJson, CreatedAt, UpdatedAt
    FROM dbo.SheetColumns
    WHERE SheetId = @SheetId
    ORDER BY [Position] ASC;
END
GO

/* =========================================================
   3) sp_Sheet_GetRows: Lấy danh sách các Hàng dữ liệu (Có phân trang)
   ========================================================= */
CREATE PROCEDURE dbo.sp_Sheet_GetRows
    @SheetId    UNIQUEIDENTIFIER,
    @PageNumber INT = 1,
    @PageSize   INT = 50
AS
BEGIN
    SET NOCOUNT ON;
    IF @PageNumber < 1 SET @PageNumber = 1;
    IF @PageSize < 1 SET @PageSize = 50;
    IF @PageSize > 500 SET @PageSize = 500;

    DECLARE @Offset INT = (@PageNumber - 1) * @PageSize;

    ;WITH R AS
    (
        SELECT RowId, SheetId, RowIndex, DataJson, [Version], CreatedAt, UpdatedAt
        FROM dbo.SheetRows
        WHERE SheetId = @SheetId
    )
    SELECT RowId, SheetId, RowIndex, DataJson, [Version], CreatedAt, UpdatedAt,
           (SELECT COUNT(1) FROM dbo.SheetRows WHERE SheetId = @SheetId) AS TotalCount
    FROM R
    ORDER BY RowIndex ASC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO

/* =========================================================
   4) sp_Sheet_SaveColumnsBulk: Đồng bộ cấu trúc Cột hàng loạt
   ========================================================= */
CREATE PROCEDURE dbo.sp_Sheet_SaveColumnsBulk
    @SheetId      UNIQUEIDENTIFIER,
    @ColumnsJson  NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Sheets WHERE SheetId = @SheetId)
            THROW 50002, N'Sheet not found.', 1;

        DECLARE @Now DATETIME2(3) = SYSUTCDATETIME();

        -- Đọc mảng JSON cột từ Client đưa vào bảng tạm
        DECLARE @IncomingCols TABLE (
            ColKey      NVARCHAR(100),
            DisplayName NVARCHAR(255),
            DataType    NVARCHAR(30),
            [Position]  INT,
            ConfigJson  NVARCHAR(MAX)
        );

        INSERT INTO @IncomingCols (ColKey, DisplayName, DataType, [Position], ConfigJson)
        SELECT ColKey, DisplayName, DataType, [Position], ConfigJson
        FROM OPENJSON(@ColumnsJson)
        WITH (
            ColKey      NVARCHAR(100) '$.ColKey',
            DisplayName NVARCHAR(255) '$.DisplayName',
            DataType    NVARCHAR(30)  '$.DataType',
            [Position]  INT           '$.Position',
            ConfigJson  NVARCHAR(MAX) '$.ConfigJson' AS JSON
        );

        -- Bước 1: XÓA những cột trên DB mà giao diện FE đã bị xóa bỏ
        DELETE FROM dbo.SheetColumns
        WHERE SheetId = @SheetId AND ColKey NOT IN (SELECT ColKey FROM @IncomingCols);

        -- Bước 2: SỬA thông tin tiêu đề, kiểu dữ liệu, vị trí của cột cũ
        UPDATE c
        SET c.DisplayName = i.DisplayName,
            c.DataType    = i.DataType,
            c.[Position]  = i.[Position],
            c.ConfigJson  = i.ConfigJson,
            c.UpdatedAt   = @Now
        FROM dbo.SheetColumns c
        INNER JOIN @IncomingCols i ON c.SheetId = @SheetId AND c.ColKey = i.ColKey;

        -- Bước 3: THÊM MỚI các cột vừa được tạo thêm trên FE
        INSERT INTO dbo.SheetColumns (ColumnId, SheetId, ColKey, DisplayName, DataType, [Position], ConfigJson, CreatedAt, UpdatedAt)
        SELECT NEWID(), @SheetId, i.ColKey, i.DisplayName, i.DataType, i.[Position], i.ConfigJson, @Now, @Now
        FROM @IncomingCols i
        WHERE i.ColKey NOT IN (SELECT ColKey FROM dbo.SheetColumns WHERE SheetId = @SheetId);

        UPDATE dbo.Sheets SET UpdatedAt = @Now WHERE SheetId = @SheetId;
        COMMIT TRANSACTION;

        -- Trả về danh sách cột sạch sau đồng bộ để FE nạp lại mạch lạc
        EXEC dbo.sp_Sheet_GetColumns @SheetId = @SheetId;
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION; THROW;
    END CATCH
END
GO

/* =========================================================
   5) sp_Sheet_SaveBulk: Đồng bộ dữ liệu dòng/ô hàng loạt (Tự động tăng Version)
   ========================================================= */
CREATE PROCEDURE dbo.sp_Sheet_SaveBulk
    @SheetId    UNIQUEIDENTIFIER,
    @RowsJson   NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Sheets WHERE SheetId = @SheetId)
            THROW 50008, N'Sheet not found.', 1;

        DECLARE @Now DATETIME2(3) = SYSUTCDATETIME();

        -- Đọc mảng JSON ô dữ liệu từ Client đưa vào bảng tạm
        DECLARE @IncomingRows TABLE (
            RowIndex BIGINT,
            DataJson NVARCHAR(MAX)
        );

        INSERT INTO @IncomingRows (RowIndex, DataJson)
        SELECT RowIndex, DataJson
        FROM OPENJSON(@RowsJson)
        WITH (
            RowIndex BIGINT '$.RowIndex',
            DataJson NVARCHAR(MAX) '$.DataJson' AS JSON
        );

        -- Bước 1: XÓA những dòng dưới DB đã bị xóa trên giao diện lưới FE
        DELETE FROM dbo.SheetRows
        WHERE SheetId = @SheetId AND RowIndex NOT IN (SELECT RowIndex FROM @IncomingRows);

        -- Bước 2: SỬA và TỰ ĐỘNG TĂNG VERSION (+1) cho các dòng bị thay đổi nội dung ô
        UPDATE r
        SET r.DataJson  = i.DataJson,
            r.[Version] = r.[Version] + 1,
            r.UpdatedAt = @Now
        FROM dbo.SheetRows r
        INNER JOIN @IncomingRows i ON r.SheetId = @SheetId AND r.RowIndex = i.RowIndex
        WHERE r.DataJson <> i.DataJson; -- Chỉ tăng version và update nếu ô dữ liệu thực sự có chỉnh sửa

        -- Bước 3: THÊM MỚI các dòng vừa gõ thêm ở dưới đáy lưới
        INSERT INTO dbo.SheetRows (RowId, SheetId, RowIndex, DataJson, [Version], CreatedAt, UpdatedAt)
        SELECT NEWID(), @SheetId, i.RowIndex, i.DataJson, 1, @Now, @Now
        FROM @IncomingRows i
        WHERE i.RowIndex NOT IN (SELECT RowIndex FROM dbo.SheetRows WHERE SheetId = @SheetId);

        UPDATE dbo.Sheets SET UpdatedAt = @Now WHERE SheetId = @SheetId;
        COMMIT TRANSACTION;

        -- Trả về dữ liệu dòng sạch để Client đồng bộ lại lưới
        EXEC dbo.sp_Sheet_GetRows @SheetId = @SheetId, @PageNumber = 1, @PageSize = 50;
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION; THROW;
    END CATCH
END
GO

/* =========================================================
   6) sp_Sheet_FilterRows: Tìm kiếm / Lọc sâu dữ liệu từ thuộc tính JSON
   ========================================================= */
CREATE PROCEDURE dbo.sp_Sheet_FilterRows
    @SheetId      UNIQUEIDENTIFIER,
    @ColKey       NVARCHAR(100),    
    @FilterValue  NVARCHAR(4000),   
    @PageNumber   INT = 1,
    @PageSize     INT = 50
AS
BEGIN
    SET NOCOUNT ON;
    IF @ColKey IS NULL OR LTRIM(RTRIM(@ColKey)) = N''
        THROW 50013, N'ColKey is required.', 1;

    IF @PageNumber < 1 SET @PageNumber = 1;
    IF @PageSize < 1 SET @PageSize = 50;
    IF @PageSize > 500 SET @PageSize = 500;

    DECLARE @Offset INT = (@PageNumber - 1) * @PageSize;
    DECLARE @JsonPath NVARCHAR(300) = N'$."' + REPLACE(@ColKey, '"', '\"') + N'"';

    ;WITH F AS
    (
        SELECT RowId, SheetId, RowIndex, DataJson, [Version], CreatedAt, UpdatedAt
        FROM dbo.SheetRows
        WHERE SheetId = @SheetId AND JSON_VALUE(DataJson, @JsonPath) = @FilterValue
    )
    SELECT RowId, SheetId, RowIndex, DataJson, [Version], CreatedAt, UpdatedAt,
        (SELECT COUNT(1) FROM dbo.SheetRows WHERE SheetId = @SheetId AND JSON_VALUE(DataJson, @JsonPath) = @FilterValue) AS TotalCount
    FROM F
    ORDER BY RowIndex ASC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO