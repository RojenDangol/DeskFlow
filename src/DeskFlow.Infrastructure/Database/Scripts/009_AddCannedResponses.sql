USE [DeskFlowDb];
GO

SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO

IF OBJECT_ID(N'dbo.CannedResponses', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CannedResponses
    (
        Id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_CannedResponses PRIMARY KEY,
        Title        NVARCHAR(120)     NOT NULL,
        Body         NVARCHAR(MAX)     NOT NULL,
        IsActive     BIT               NOT NULL CONSTRAINT DF_CannedResponses_IsActive DEFAULT (1),
        CreatedById  NVARCHAR(450)     NULL,
        CreatedAtUtc DATETIME2(7)      NOT NULL CONSTRAINT DF_CannedResponses_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        UpdatedAtUtc DATETIME2(7)      NULL,
        CONSTRAINT FK_CannedResponses_CreatedBy FOREIGN KEY (CreatedById) REFERENCES dbo.AspNetUsers (Id),
        CONSTRAINT CK_CannedResponses_Title CHECK (LEN(LTRIM(RTRIM(Title))) > 0),
        CONSTRAINT CK_CannedResponses_Body CHECK (LEN(LTRIM(RTRIM(Body))) > 0)
    );

    CREATE INDEX IX_CannedResponses_IsActive_Title ON dbo.CannedResponses (IsActive, Title);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_CannedResponse_GetAll
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        r.Id,
        r.Title,
        r.Body,
        r.IsActive,
        r.CreatedById,
        ISNULL(p.FullName, u.Email) AS CreatedByName,
        r.CreatedAtUtc,
        r.UpdatedAtUtc
    FROM dbo.CannedResponses r
    LEFT JOIN dbo.AspNetUsers u ON u.Id = r.CreatedById
    LEFT JOIN dbo.UserProfiles p ON p.UserId = r.CreatedById
    ORDER BY r.IsActive DESC, r.Title, r.Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_CannedResponse_GetActive
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        r.Id,
        r.Title,
        r.Body,
        r.IsActive,
        r.CreatedById,
        ISNULL(p.FullName, u.Email) AS CreatedByName,
        r.CreatedAtUtc,
        r.UpdatedAtUtc
    FROM dbo.CannedResponses r
    LEFT JOIN dbo.AspNetUsers u ON u.Id = r.CreatedById
    LEFT JOIN dbo.UserProfiles p ON p.UserId = r.CreatedById
    WHERE r.IsActive = 1
    ORDER BY r.Title, r.Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_CannedResponse_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        r.Id,
        r.Title,
        r.Body,
        r.IsActive,
        r.CreatedById,
        ISNULL(p.FullName, u.Email) AS CreatedByName,
        r.CreatedAtUtc,
        r.UpdatedAtUtc
    FROM dbo.CannedResponses r
    LEFT JOIN dbo.AspNetUsers u ON u.Id = r.CreatedById
    LEFT JOIN dbo.UserProfiles p ON p.UserId = r.CreatedById
    WHERE r.Id = @Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_CannedResponse_Create
    @Title       NVARCHAR(120),
    @Body        NVARCHAR(MAX),
    @CreatedById NVARCHAR(450) = NULL,
    @Id          INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF LEN(LTRIM(RTRIM(@Title))) = 0
    BEGIN
        RAISERROR(N'Title is required.', 16, 1);
        RETURN;
    END

    IF LEN(LTRIM(RTRIM(@Body))) = 0
    BEGIN
        RAISERROR(N'Body is required.', 16, 1);
        RETURN;
    END

    INSERT INTO dbo.CannedResponses (Title, Body, IsActive, CreatedById)
    VALUES (LTRIM(RTRIM(@Title)), LTRIM(RTRIM(@Body)), 1, @CreatedById);

    SET @Id = CAST(SCOPE_IDENTITY() AS INT);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_CannedResponse_Update
    @Id       INT,
    @Title    NVARCHAR(120),
    @Body     NVARCHAR(MAX),
    @IsActive BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF LEN(LTRIM(RTRIM(@Title))) = 0
    BEGIN
        RAISERROR(N'Title is required.', 16, 1);
        RETURN 0;
    END

    IF LEN(LTRIM(RTRIM(@Body))) = 0
    BEGIN
        RAISERROR(N'Body is required.', 16, 1);
        RETURN 0;
    END

    UPDATE dbo.CannedResponses
    SET Title = LTRIM(RTRIM(@Title)),
        Body = LTRIM(RTRIM(@Body)),
        IsActive = @IsActive,
        UpdatedAtUtc = SYSUTCDATETIME()
    WHERE Id = @Id;

    RETURN @@ROWCOUNT;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_CannedResponse_Deactivate
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.CannedResponses
    SET IsActive = 0,
        UpdatedAtUtc = SYSUTCDATETIME()
    WHERE Id = @Id;

    RETURN @@ROWCOUNT;
END
GO
