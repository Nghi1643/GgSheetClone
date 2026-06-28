/* =========================================================
   0) CREATE DATABASE
   ========================================================= */
IF DB_ID(N'GgSheetDemo') IS NULL
BEGIN
    CREATE DATABASE GgSheetDemo;
END
GO

USE GgSheetDemo;
GO

/* =========================================================
   1) DROP OLD OBJECTS (optional for rerun)
   ========================================================= */
IF OBJECT_ID(N'dbo.sp_Sheet_FilterRows', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_Sheet_FilterRows;
IF OBJECT_ID(N'dbo.sp_Sheet_DeleteRow', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_Sheet_DeleteRow;
IF OBJECT_ID(N'dbo.sp_Sheet_UpsertRow', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_Sheet_UpsertRow;
IF OBJECT_ID(N'dbo.sp_Sheet_GetRows', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_Sheet_GetRows;
IF OBJECT_ID(N'dbo.sp_Sheet_GetColumns', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_Sheet_GetColumns;
IF OBJECT_ID(N'dbo.sp_Sheet_AddColumn', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_Sheet_AddColumn;
IF OBJECT_ID(N'dbo.sp_Sheet_Create', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_Sheet_Create;
GO

IF OBJECT_ID(N'dbo.SheetRows', N'U') IS NOT NULL DROP TABLE dbo.SheetRows;
IF OBJECT_ID(N'dbo.SheetColumns', N'U') IS NOT NULL DROP TABLE dbo.SheetColumns;
IF OBJECT_ID(N'dbo.Sheets', N'U') IS NOT NULL DROP TABLE dbo.Sheets;
GO

/* =========================================================
   2) TABLES
   ========================================================= */
CREATE TABLE dbo.Sheets
(
    SheetId      UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_Sheets PRIMARY KEY DEFAULT NEWID(),
    [Name]       NVARCHAR(255)    NOT NULL,
    CreatedAt    DATETIME2(3)     NOT NULL CONSTRAINT DF_Sheets_CreatedAt DEFAULT SYSUTCDATETIME(),
    UpdatedAt    DATETIME2(3)     NOT NULL CONSTRAINT DF_Sheets_UpdatedAt DEFAULT SYSUTCDATETIME()
);
GO

CREATE TABLE dbo.SheetColumns
(
    ColumnId      UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_SheetColumns PRIMARY KEY DEFAULT NEWID(),
    SheetId       UNIQUEIDENTIFIER NOT NULL,
    ColKey        NVARCHAR(100)    NOT NULL,   -- ex: col_1, customer_name
    DisplayName   NVARCHAR(255)    NOT NULL,   -- ex: Customer Name
    DataType      NVARCHAR(30)     NOT NULL,   -- text|number|date|bool
    [Position]    INT              NOT NULL,
    ConfigJson    NVARCHAR(MAX)    NULL,
    CreatedAt     DATETIME2(3)     NOT NULL CONSTRAINT DF_SheetColumns_CreatedAt DEFAULT SYSUTCDATETIME(),
    UpdatedAt     DATETIME2(3)     NOT NULL CONSTRAINT DF_SheetColumns_UpdatedAt DEFAULT SYSUTCDATETIME(),

    CONSTRAINT FK_SheetColumns_Sheets
        FOREIGN KEY (SheetId) REFERENCES dbo.Sheets(SheetId),

    CONSTRAINT UQ_SheetColumns_Sheet_ColKey
        UNIQUE (SheetId, ColKey),

    CONSTRAINT UQ_SheetColumns_Sheet_Position
        UNIQUE (SheetId, [Position]),

    CONSTRAINT CK_SheetColumns_DataType
        CHECK (DataType IN (N'text', N'number', N'date', N'bool'))
);
GO

CREATE TABLE dbo.SheetRows
(
    RowId         UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_SheetRows PRIMARY KEY DEFAULT NEWID(),
    SheetId       UNIQUEIDENTIFIER NOT NULL,
    RowIndex      BIGINT           NOT NULL,
    DataJson      NVARCHAR(MAX)    NOT NULL,
    [Version]     INT              NOT NULL CONSTRAINT DF_SheetRows_Version DEFAULT 1,
    CreatedAt     DATETIME2(3)     NOT NULL CONSTRAINT DF_SheetRows_CreatedAt DEFAULT SYSUTCDATETIME(),
    UpdatedAt     DATETIME2(3)     NOT NULL CONSTRAINT DF_SheetRows_UpdatedAt DEFAULT SYSUTCDATETIME(),

    CONSTRAINT FK_SheetRows_Sheets
        FOREIGN KEY (SheetId) REFERENCES dbo.Sheets(SheetId),

    CONSTRAINT UQ_SheetRows_Sheet_RowIndex
        UNIQUE (SheetId, RowIndex),

    CONSTRAINT CK_SheetRows_DataJson_IsJson
        CHECK (ISJSON(DataJson) = 1)
);
GO

/* =========================================================
   3) INDEXES
   ========================================================= */
CREATE INDEX IX_SheetColumns_Sheet_Position
    ON dbo.SheetColumns(SheetId, [Position]);

CREATE INDEX IX_SheetRows_Sheet_RowIndex
    ON dbo.SheetRows(SheetId, RowIndex);

CREATE INDEX IX_SheetRows_Sheet_UpdatedAt
    ON dbo.SheetRows(SheetId, UpdatedAt DESC);
GO

/* =========================================================
   4) STORED PROCEDURES (MVP)
   ========================================================= */

-- 4.1 Create sheet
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

-- 4.2 Add column
CREATE PROCEDURE dbo.sp_Sheet_AddColumn
    @SheetId       UNIQUEIDENTIFIER,
    @ColKey        NVARCHAR(100),
    @DisplayName   NVARCHAR(255),
    @DataType      NVARCHAR(30),
    @Position      INT,
    @ConfigJson    NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Sheets WHERE SheetId = @SheetId)
        THROW 50002, N'Sheet not found.', 1;

    IF @ColKey IS NULL OR LTRIM(RTRIM(@ColKey)) = N''
        THROW 50003, N'ColKey is required.', 1;

    IF @DisplayName IS NULL OR LTRIM(RTRIM(@DisplayName)) = N''
        THROW 50004, N'DisplayName is required.', 1;

    IF @DataType NOT IN (N'text', N'number', N'date', N'bool')
        THROW 50005, N'Invalid DataType. Allowed: text, number, date, bool.', 1;

    IF @Position IS NULL OR @Position < 1
        THROW 50006, N'Position must be >= 1.', 1;

    IF @ConfigJson IS NOT NULL AND ISJSON(@ConfigJson) <> 1
        THROW 50007, N'ConfigJson is not valid JSON.', 1;

    DECLARE @NewColumnId UNIQUEIDENTIFIER = NEWID();

    INSERT INTO dbo.SheetColumns
    (
        ColumnId, SheetId, ColKey, DisplayName, DataType, [Position], ConfigJson
    )
    VALUES
    (
        @NewColumnId, @SheetId, LTRIM(RTRIM(@ColKey)), LTRIM(RTRIM(@DisplayName)), @DataType, @Position, @ConfigJson
    );

    UPDATE dbo.Sheets
    SET UpdatedAt = SYSUTCDATETIME()
    WHERE SheetId = @SheetId;

    SELECT ColumnId, SheetId, ColKey, DisplayName, DataType, [Position], ConfigJson, CreatedAt, UpdatedAt
    FROM dbo.SheetColumns
    WHERE ColumnId = @NewColumnId;
END
GO

-- 4.3 Get columns
CREATE PROCEDURE dbo.sp_Sheet_GetColumns
    @SheetId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        ColumnId, SheetId, ColKey, DisplayName, DataType, [Position], ConfigJson, CreatedAt, UpdatedAt
    FROM dbo.SheetColumns
    WHERE SheetId = @SheetId
    ORDER BY [Position] ASC;
END
GO

-- 4.4 Get rows (paging)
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
        SELECT
            RowId, SheetId, RowIndex, DataJson, [Version], CreatedAt, UpdatedAt
        FROM dbo.SheetRows
        WHERE SheetId = @SheetId
    )
    SELECT
        RowId, SheetId, RowIndex, DataJson, [Version], CreatedAt, UpdatedAt,
        (SELECT COUNT(1) FROM dbo.SheetRows WHERE SheetId = @SheetId) AS TotalCount
    FROM R
    ORDER BY RowIndex ASC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO

-- 4.5 Upsert row (insert/update by RowId optional, else by SheetId+RowIndex)
CREATE PROCEDURE dbo.sp_Sheet_UpsertRow
    @SheetId       UNIQUEIDENTIFIER,
    @RowId         UNIQUEIDENTIFIER = NULL,
    @RowIndex      BIGINT,
    @DataJson      NVARCHAR(MAX),
    @ExpectedVersion INT = NULL   -- optional optimistic concurrency
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Sheets WHERE SheetId = @SheetId)
        THROW 50008, N'Sheet not found.', 1;

    IF @RowIndex IS NULL OR @RowIndex < 1
        THROW 50009, N'RowIndex must be >= 1.', 1;

    IF @DataJson IS NULL OR ISJSON(@DataJson) <> 1
        THROW 50010, N'DataJson is required and must be valid JSON.', 1;

    DECLARE @Now DATETIME2(3) = SYSUTCDATETIME();

    -- If RowId provided and exists -> update
    IF @RowId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.SheetRows WHERE RowId = @RowId AND SheetId = @SheetId)
    BEGIN
        IF @ExpectedVersion IS NULL
        BEGIN
            UPDATE dbo.SheetRows
            SET RowIndex  = @RowIndex,
                DataJson  = @DataJson,
                [Version] = [Version] + 1,
                UpdatedAt = @Now
            WHERE RowId = @RowId
              AND SheetId = @SheetId;
        END
        ELSE
        BEGIN
            UPDATE dbo.SheetRows
            SET RowIndex  = @RowIndex,
                DataJson  = @DataJson,
                [Version] = [Version] + 1,
                UpdatedAt = @Now
            WHERE RowId = @RowId
              AND SheetId = @SheetId
              AND [Version] = @ExpectedVersion;

            IF @@ROWCOUNT = 0
                THROW 50011, N'Concurrency conflict: version mismatch.', 1;
        END
    END
    ELSE
    BEGIN
        -- Try update by unique key (SheetId, RowIndex)
        IF EXISTS (SELECT 1 FROM dbo.SheetRows WHERE SheetId = @SheetId AND RowIndex = @RowIndex)
        BEGIN
            IF @ExpectedVersion IS NULL
            BEGIN
                UPDATE dbo.SheetRows
                SET DataJson  = @DataJson,
                    [Version] = [Version] + 1,
                    UpdatedAt = @Now
                WHERE SheetId = @SheetId
                  AND RowIndex = @RowIndex;
            END
            ELSE
            BEGIN
                UPDATE dbo.SheetRows
                SET DataJson  = @DataJson,
                    [Version] = [Version] + 1,
                    UpdatedAt = @Now
                WHERE SheetId = @SheetId
                  AND RowIndex = @RowIndex
                  AND [Version] = @ExpectedVersion;

                IF @@ROWCOUNT = 0
                    THROW 50011, N'Concurrency conflict: version mismatch.', 1;
            END
        END
        ELSE
        BEGIN
            SET @RowId = NEWID();

            INSERT INTO dbo.SheetRows
            (
                RowId, SheetId, RowIndex, DataJson, [Version], CreatedAt, UpdatedAt
            )
            VALUES
            (
                @RowId, @SheetId, @RowIndex, @DataJson, 1, @Now, @Now
            );
        END
    END

    UPDATE dbo.Sheets
    SET UpdatedAt = @Now
    WHERE SheetId = @SheetId;

    SELECT TOP 1
        RowId, SheetId, RowIndex, DataJson, [Version], CreatedAt, UpdatedAt
    FROM dbo.SheetRows
    WHERE SheetId = @SheetId
      AND (RowId = @RowId OR RowIndex = @RowIndex)
    ORDER BY UpdatedAt DESC;
END
GO

-- 4.6 Delete row
CREATE PROCEDURE dbo.sp_Sheet_DeleteRow
    @SheetId UNIQUEIDENTIFIER,
    @RowId   UNIQUEIDENTIFIER = NULL,
    @RowIndex BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @RowId IS NULL AND @RowIndex IS NULL
        THROW 50012, N'Provide RowId or RowIndex to delete.', 1;

    IF @RowId IS NOT NULL
    BEGIN
        DELETE FROM dbo.SheetRows
        WHERE SheetId = @SheetId
          AND RowId = @RowId;
    END
    ELSE
    BEGIN
        DELETE FROM dbo.SheetRows
        WHERE SheetId = @SheetId
          AND RowIndex = @RowIndex;
    END

    UPDATE dbo.Sheets
    SET UpdatedAt = SYSUTCDATETIME()
    WHERE SheetId = @SheetId;

    SELECT @@ROWCOUNT AS AffectedRows;
END
GO

-- 4.7 Filter rows by one JSON column
CREATE PROCEDURE dbo.sp_Sheet_FilterRows
    @SheetId      UNIQUEIDENTIFIER,
    @ColKey       NVARCHAR(100),    -- ex: col_1
    @FilterValue  NVARCHAR(4000),   -- compare as string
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
        SELECT
            RowId, SheetId, RowIndex, DataJson, [Version], CreatedAt, UpdatedAt
        FROM dbo.SheetRows
        WHERE SheetId = @SheetId
          AND JSON_VALUE(DataJson, @JsonPath) = @FilterValue
    )
    SELECT
        RowId, SheetId, RowIndex, DataJson, [Version], CreatedAt, UpdatedAt,
        (SELECT COUNT(1)
         FROM dbo.SheetRows
         WHERE SheetId = @SheetId
           AND JSON_VALUE(DataJson, @JsonPath) = @FilterValue) AS TotalCount
    FROM F
    ORDER BY RowIndex ASC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO

/* =========================================================
   5) SAMPLE DATA
   ========================================================= */
DECLARE @Sheet TABLE (SheetId UNIQUEIDENTIFIER, [Name] NVARCHAR(255), CreatedAt DATETIME2(3), UpdatedAt DATETIME2(3));
INSERT INTO @Sheet
EXEC dbo.sp_Sheet_Create @Name = N'Demo Sheet';

DECLARE @SheetId UNIQUEIDENTIFIER = (SELECT TOP 1 SheetId FROM @Sheet);

EXEC dbo.sp_Sheet_AddColumn @SheetId=@SheetId, @ColKey=N'col_1', @DisplayName=N'Name',   @DataType=N'text',   @Position=1, @ConfigJson=NULL;
EXEC dbo.sp_Sheet_AddColumn @SheetId=@SheetId, @ColKey=N'col_2', @DisplayName=N'Age',    @DataType=N'number', @Position=2, @ConfigJson=NULL;
EXEC dbo.sp_Sheet_AddColumn @SheetId=@SheetId, @ColKey=N'col_3', @DisplayName=N'Active', @DataType=N'bool',   @Position=3, @ConfigJson=NULL;

EXEC dbo.sp_Sheet_UpsertRow
    @SheetId=@SheetId,
    @RowIndex=1,
    @DataJson=N'{"col_1":"Alice","col_2":25,"col_3":true}';

EXEC dbo.sp_Sheet_UpsertRow
    @SheetId=@SheetId,
    @RowIndex=2,
    @DataJson=N'{"col_1":"Bob","col_2":30,"col_3":false}';

-- Test queries
EXEC dbo.sp_Sheet_GetColumns @SheetId=@SheetId;
EXEC dbo.sp_Sheet_GetRows @SheetId=@SheetId, @PageNumber=1, @PageSize=50;
EXEC dbo.sp_Sheet_FilterRows @SheetId=@SheetId, @ColKey=N'col_1', @FilterValue=N'Alice', @PageNumber=1, @PageSize=50;
GO/* =========================================================
   0) CREATE DATABASE
   ========================================================= */
IF DB_ID(N'GgSheetDemo') IS NULL
BEGIN
    CREATE DATABASE GgSheetDemo;
END
GO

USE GgSheetDemo;
GO

/* =========================================================
   1) DROP OLD OBJECTS (optional for rerun)
   ========================================================= */
IF OBJECT_ID(N'dbo.sp_Sheet_FilterRows', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_Sheet_FilterRows;
IF OBJECT_ID(N'dbo.sp_Sheet_DeleteRow', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_Sheet_DeleteRow;
IF OBJECT_ID(N'dbo.sp_Sheet_UpsertRow', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_Sheet_UpsertRow;
IF OBJECT_ID(N'dbo.sp_Sheet_GetRows', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_Sheet_GetRows;
IF OBJECT_ID(N'dbo.sp_Sheet_GetColumns', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_Sheet_GetColumns;
IF OBJECT_ID(N'dbo.sp_Sheet_AddColumn', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_Sheet_AddColumn;
IF OBJECT_ID(N'dbo.sp_Sheet_Create', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_Sheet_Create;
GO

IF OBJECT_ID(N'dbo.SheetRows', N'U') IS NOT NULL DROP TABLE dbo.SheetRows;
IF OBJECT_ID(N'dbo.SheetColumns', N'U') IS NOT NULL DROP TABLE dbo.SheetColumns;
IF OBJECT_ID(N'dbo.Sheets', N'U') IS NOT NULL DROP TABLE dbo.Sheets;
GO

/* =========================================================
   2) TABLES
   ========================================================= */
CREATE TABLE dbo.Sheets
(
    SheetId      UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_Sheets PRIMARY KEY DEFAULT NEWID(),
    [Name]       NVARCHAR(255)    NOT NULL,
    CreatedAt    DATETIME2(3)     NOT NULL CONSTRAINT DF_Sheets_CreatedAt DEFAULT SYSUTCDATETIME(),
    UpdatedAt    DATETIME2(3)     NOT NULL CONSTRAINT DF_Sheets_UpdatedAt DEFAULT SYSUTCDATETIME()
);
GO

CREATE TABLE dbo.SheetColumns
(
    ColumnId      UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_SheetColumns PRIMARY KEY DEFAULT NEWID(),
    SheetId       UNIQUEIDENTIFIER NOT NULL,
    ColKey        NVARCHAR(100)    NOT NULL,   -- ex: col_1, customer_name
    DisplayName   NVARCHAR(255)    NOT NULL,   -- ex: Customer Name
    DataType      NVARCHAR(30)     NOT NULL,   -- text|number|date|bool
    [Position]    INT              NOT NULL,
    ConfigJson    NVARCHAR(MAX)    NULL,
    CreatedAt     DATETIME2(3)     NOT NULL CONSTRAINT DF_SheetColumns_CreatedAt DEFAULT SYSUTCDATETIME(),
    UpdatedAt     DATETIME2(3)     NOT NULL CONSTRAINT DF_SheetColumns_UpdatedAt DEFAULT SYSUTCDATETIME(),

    CONSTRAINT FK_SheetColumns_Sheets
        FOREIGN KEY (SheetId) REFERENCES dbo.Sheets(SheetId),

    CONSTRAINT UQ_SheetColumns_Sheet_ColKey
        UNIQUE (SheetId, ColKey),

    CONSTRAINT UQ_SheetColumns_Sheet_Position
        UNIQUE (SheetId, [Position]),

    CONSTRAINT CK_SheetColumns_DataType
        CHECK (DataType IN (N'text', N'number', N'date', N'bool'))
);
GO

CREATE TABLE dbo.SheetRows
(
    RowId         UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_SheetRows PRIMARY KEY DEFAULT NEWID(),
    SheetId       UNIQUEIDENTIFIER NOT NULL,
    RowIndex      BIGINT           NOT NULL,
    DataJson      NVARCHAR(MAX)    NOT NULL,
    [Version]     INT              NOT NULL CONSTRAINT DF_SheetRows_Version DEFAULT 1,
    CreatedAt     DATETIME2(3)     NOT NULL CONSTRAINT DF_SheetRows_CreatedAt DEFAULT SYSUTCDATETIME(),
    UpdatedAt     DATETIME2(3)     NOT NULL CONSTRAINT DF_SheetRows_UpdatedAt DEFAULT SYSUTCDATETIME(),

    CONSTRAINT FK_SheetRows_Sheets
        FOREIGN KEY (SheetId) REFERENCES dbo.Sheets(SheetId),

    CONSTRAINT UQ_SheetRows_Sheet_RowIndex
        UNIQUE (SheetId, RowIndex),

    CONSTRAINT CK_SheetRows_DataJson_IsJson
        CHECK (ISJSON(DataJson) = 1)
);
GO

/* =========================================================
   3) INDEXES
   ========================================================= */
CREATE INDEX IX_SheetColumns_Sheet_Position
    ON dbo.SheetColumns(SheetId, [Position]);

CREATE INDEX IX_SheetRows_Sheet_RowIndex
    ON dbo.SheetRows(SheetId, RowIndex);

CREATE INDEX IX_SheetRows_Sheet_UpdatedAt
    ON dbo.SheetRows(SheetId, UpdatedAt DESC);
GO

/* =========================================================
   4) STORED PROCEDURES (MVP)
   ========================================================= */

-- 4.1 Create sheet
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

-- 4.2 Add column
CREATE PROCEDURE dbo.sp_Sheet_AddColumn
    @SheetId       UNIQUEIDENTIFIER,
    @ColKey        NVARCHAR(100),
    @DisplayName   NVARCHAR(255),
    @DataType      NVARCHAR(30),
    @Position      INT,
    @ConfigJson    NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Sheets WHERE SheetId = @SheetId)
        THROW 50002, N'Sheet not found.', 1;

    IF @ColKey IS NULL OR LTRIM(RTRIM(@ColKey)) = N''
        THROW 50003, N'ColKey is required.', 1;

    IF @DisplayName IS NULL OR LTRIM(RTRIM(@DisplayName)) = N''
        THROW 50004, N'DisplayName is required.', 1;

    IF @DataType NOT IN (N'text', N'number', N'date', N'bool')
        THROW 50005, N'Invalid DataType. Allowed: text, number, date, bool.', 1;

    IF @Position IS NULL OR @Position < 1
        THROW 50006, N'Position must be >= 1.', 1;

    IF @ConfigJson IS NOT NULL AND ISJSON(@ConfigJson) <> 1
        THROW 50007, N'ConfigJson is not valid JSON.', 1;

    DECLARE @NewColumnId UNIQUEIDENTIFIER = NEWID();

    INSERT INTO dbo.SheetColumns
    (
        ColumnId, SheetId, ColKey, DisplayName, DataType, [Position], ConfigJson
    )
    VALUES
    (
        @NewColumnId, @SheetId, LTRIM(RTRIM(@ColKey)), LTRIM(RTRIM(@DisplayName)), @DataType, @Position, @ConfigJson
    );

    UPDATE dbo.Sheets
    SET UpdatedAt = SYSUTCDATETIME()
    WHERE SheetId = @SheetId;

    SELECT ColumnId, SheetId, ColKey, DisplayName, DataType, [Position], ConfigJson, CreatedAt, UpdatedAt
    FROM dbo.SheetColumns
    WHERE ColumnId = @NewColumnId;
END
GO

-- 4.3 Get columns
CREATE PROCEDURE dbo.sp_Sheet_GetColumns
    @SheetId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        ColumnId, SheetId, ColKey, DisplayName, DataType, [Position], ConfigJson, CreatedAt, UpdatedAt
    FROM dbo.SheetColumns
    WHERE SheetId = @SheetId
    ORDER BY [Position] ASC;
END
GO

-- 4.4 Get rows (paging)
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
        SELECT
            RowId, SheetId, RowIndex, DataJson, [Version], CreatedAt, UpdatedAt
        FROM dbo.SheetRows
        WHERE SheetId = @SheetId
    )
    SELECT
        RowId, SheetId, RowIndex, DataJson, [Version], CreatedAt, UpdatedAt,
        (SELECT COUNT(1) FROM dbo.SheetRows WHERE SheetId = @SheetId) AS TotalCount
    FROM R
    ORDER BY RowIndex ASC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO

-- 4.5 Upsert row (insert/update by RowId optional, else by SheetId+RowIndex)
CREATE PROCEDURE dbo.sp_Sheet_UpsertRow
    @SheetId       UNIQUEIDENTIFIER,
    @RowId         UNIQUEIDENTIFIER = NULL,
    @RowIndex      BIGINT,
    @DataJson      NVARCHAR(MAX),
    @ExpectedVersion INT = NULL   -- optional optimistic concurrency
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Sheets WHERE SheetId = @SheetId)
        THROW 50008, N'Sheet not found.', 1;

    IF @RowIndex IS NULL OR @RowIndex < 1
        THROW 50009, N'RowIndex must be >= 1.', 1;

    IF @DataJson IS NULL OR ISJSON(@DataJson) <> 1
        THROW 50010, N'DataJson is required and must be valid JSON.', 1;

    DECLARE @Now DATETIME2(3) = SYSUTCDATETIME();

    -- If RowId provided and exists -> update
    IF @RowId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.SheetRows WHERE RowId = @RowId AND SheetId = @SheetId)
    BEGIN
        IF @ExpectedVersion IS NULL
        BEGIN
            UPDATE dbo.SheetRows
            SET RowIndex  = @RowIndex,
                DataJson  = @DataJson,
                [Version] = [Version] + 1,
                UpdatedAt = @Now
            WHERE RowId = @RowId
              AND SheetId = @SheetId;
        END
        ELSE
        BEGIN
            UPDATE dbo.SheetRows
            SET RowIndex  = @RowIndex,
                DataJson  = @DataJson,
                [Version] = [Version] + 1,
                UpdatedAt = @Now
            WHERE RowId = @RowId
              AND SheetId = @SheetId
              AND [Version] = @ExpectedVersion;

            IF @@ROWCOUNT = 0
                THROW 50011, N'Concurrency conflict: version mismatch.', 1;
        END
    END
    ELSE
    BEGIN
        -- Try update by unique key (SheetId, RowIndex)
        IF EXISTS (SELECT 1 FROM dbo.SheetRows WHERE SheetId = @SheetId AND RowIndex = @RowIndex)
        BEGIN
            IF @ExpectedVersion IS NULL
            BEGIN
                UPDATE dbo.SheetRows
                SET DataJson  = @DataJson,
                    [Version] = [Version] + 1,
                    UpdatedAt = @Now
                WHERE SheetId = @SheetId
                  AND RowIndex = @RowIndex;
            END
            ELSE
            BEGIN
                UPDATE dbo.SheetRows
                SET DataJson  = @DataJson,
                    [Version] = [Version] + 1,
                    UpdatedAt = @Now
                WHERE SheetId = @SheetId
                  AND RowIndex = @RowIndex
                  AND [Version] = @ExpectedVersion;

                IF @@ROWCOUNT = 0
                    THROW 50011, N'Concurrency conflict: version mismatch.', 1;
            END
        END
        ELSE
        BEGIN
            SET @RowId = NEWID();

            INSERT INTO dbo.SheetRows
            (
                RowId, SheetId, RowIndex, DataJson, [Version], CreatedAt, UpdatedAt
            )
            VALUES
            (
                @RowId, @SheetId, @RowIndex, @DataJson, 1, @Now, @Now
            );
        END
    END

    UPDATE dbo.Sheets
    SET UpdatedAt = @Now
    WHERE SheetId = @SheetId;

    SELECT TOP 1
        RowId, SheetId, RowIndex, DataJson, [Version], CreatedAt, UpdatedAt
    FROM dbo.SheetRows
    WHERE SheetId = @SheetId
      AND (RowId = @RowId OR RowIndex = @RowIndex)
    ORDER BY UpdatedAt DESC;
END
GO

-- 4.6 Delete row
CREATE PROCEDURE dbo.sp_Sheet_DeleteRow
    @SheetId UNIQUEIDENTIFIER,
    @RowId   UNIQUEIDENTIFIER = NULL,
    @RowIndex BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @RowId IS NULL AND @RowIndex IS NULL
        THROW 50012, N'Provide RowId or RowIndex to delete.', 1;

    IF @RowId IS NOT NULL
    BEGIN
        DELETE FROM dbo.SheetRows
        WHERE SheetId = @SheetId
          AND RowId = @RowId;
    END
    ELSE
    BEGIN
        DELETE FROM dbo.SheetRows
        WHERE SheetId = @SheetId
          AND RowIndex = @RowIndex;
    END

    UPDATE dbo.Sheets
    SET UpdatedAt = SYSUTCDATETIME()
    WHERE SheetId = @SheetId;

    SELECT @@ROWCOUNT AS AffectedRows;
END
GO

-- 4.7 Filter rows by one JSON column
CREATE PROCEDURE dbo.sp_Sheet_FilterRows
    @SheetId      UNIQUEIDENTIFIER,
    @ColKey       NVARCHAR(100),    -- ex: col_1
    @FilterValue  NVARCHAR(4000),   -- compare as string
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
        SELECT
            RowId, SheetId, RowIndex, DataJson, [Version], CreatedAt, UpdatedAt
        FROM dbo.SheetRows
        WHERE SheetId = @SheetId
          AND JSON_VALUE(DataJson, @JsonPath) = @FilterValue
    )
    SELECT
        RowId, SheetId, RowIndex, DataJson, [Version], CreatedAt, UpdatedAt,
        (SELECT COUNT(1)
         FROM dbo.SheetRows
         WHERE SheetId = @SheetId
           AND JSON_VALUE(DataJson, @JsonPath) = @FilterValue) AS TotalCount
    FROM F
    ORDER BY RowIndex ASC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO

/* =========================================================
   5) SAMPLE DATA
   ========================================================= */
DECLARE @Sheet TABLE (SheetId UNIQUEIDENTIFIER, [Name] NVARCHAR(255), CreatedAt DATETIME2(3), UpdatedAt DATETIME2(3));
INSERT INTO @Sheet
EXEC dbo.sp_Sheet_Create @Name = N'Demo Sheet';

DECLARE @SheetId UNIQUEIDENTIFIER = (SELECT TOP 1 SheetId FROM @Sheet);

EXEC dbo.sp_Sheet_AddColumn @SheetId=@SheetId, @ColKey=N'col_1', @DisplayName=N'Name',   @DataType=N'text',   @Position=1, @ConfigJson=NULL;
EXEC dbo.sp_Sheet_AddColumn @SheetId=@SheetId, @ColKey=N'col_2', @DisplayName=N'Age',    @DataType=N'number', @Position=2, @ConfigJson=NULL;
EXEC dbo.sp_Sheet_AddColumn @SheetId=@SheetId, @ColKey=N'col_3', @DisplayName=N'Active', @DataType=N'bool',   @Position=3, @ConfigJson=NULL;

EXEC dbo.sp_Sheet_UpsertRow
    @SheetId=@SheetId,
    @RowIndex=1,
    @DataJson=N'{"col_1":"Alice","col_2":25,"col_3":true}';

EXEC dbo.sp_Sheet_UpsertRow
    @SheetId=@SheetId,
    @RowIndex=2,
    @DataJson=N'{"col_1":"Bob","col_2":30,"col_3":false}';

-- Test queries
EXEC dbo.sp_Sheet_GetColumns @SheetId=@SheetId;
EXEC dbo.sp_Sheet_GetRows @SheetId=@SheetId, @PageNumber=1, @PageSize=50;
EXEC dbo.sp_Sheet_FilterRows @SheetId=@SheetId, @ColKey=N'col_1', @FilterValue=N'Alice', @PageNumber=1, @PageSize=50;
GO