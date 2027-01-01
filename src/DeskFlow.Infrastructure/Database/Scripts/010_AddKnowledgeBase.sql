USE [DeskFlowDb];
GO

SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO

IF OBJECT_ID(N'dbo.KnowledgeArticles', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.KnowledgeArticles
    (
        Id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_KnowledgeArticles PRIMARY KEY,
        Title        NVARCHAR(200)     NOT NULL,
        Summary      NVARCHAR(500)     NULL,
        Body         NVARCHAR(MAX)     NOT NULL,
        CategoryId   INT               NULL,
        Status       TINYINT           NOT NULL CONSTRAINT DF_KnowledgeArticles_Status DEFAULT (1),
        AuthorId     NVARCHAR(450)     NULL,
        PublishedAtUtc DATETIME2(7)    NULL,
        CreatedAtUtc DATETIME2(7)      NOT NULL CONSTRAINT DF_KnowledgeArticles_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        UpdatedAtUtc DATETIME2(7)      NULL,
        CONSTRAINT FK_KnowledgeArticles_Category FOREIGN KEY (CategoryId) REFERENCES dbo.Categories (Id),
        CONSTRAINT FK_KnowledgeArticles_Author FOREIGN KEY (AuthorId) REFERENCES dbo.AspNetUsers (Id),
        CONSTRAINT CK_KnowledgeArticles_Title CHECK (LEN(LTRIM(RTRIM(Title))) > 0),
        CONSTRAINT CK_KnowledgeArticles_Body CHECK (LEN(LTRIM(RTRIM(Body))) > 0),
        CONSTRAINT CK_KnowledgeArticles_Status CHECK (Status IN (1, 2))
    );

    CREATE INDEX IX_KnowledgeArticles_Status_PublishedAtUtc ON dbo.KnowledgeArticles (Status, PublishedAtUtc DESC, Id DESC);
    CREATE INDEX IX_KnowledgeArticles_CategoryId ON dbo.KnowledgeArticles (CategoryId);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_KnowledgeArticle_GetPublished
    @Search     NVARCHAR(200) = NULL,
    @CategoryId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT
        a.Id,
        a.Title,
        a.Summary,
        a.Body,
        a.CategoryId,
        c.Name AS CategoryName,
        a.Status,
        a.AuthorId,
        ISNULL(p.FullName, u.Email) AS AuthorName,
        a.PublishedAtUtc,
        a.CreatedAtUtc,
        a.UpdatedAtUtc
    FROM dbo.KnowledgeArticles a
    LEFT JOIN dbo.Categories c ON c.Id = a.CategoryId
    LEFT JOIN dbo.AspNetUsers u ON u.Id = a.AuthorId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = a.AuthorId
    WHERE a.Status = 2
      AND (@CategoryId IS NULL OR a.CategoryId = @CategoryId)
      AND (
            @Search IS NULL
            OR a.Title LIKE N'%' + @Search + N'%'
            OR ISNULL(a.Summary, N'') LIKE N'%' + @Search + N'%'
            OR a.Body LIKE N'%' + @Search + N'%'
          )
    ORDER BY a.PublishedAtUtc DESC, a.Id DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_KnowledgeArticle_GetManage
    @Search     NVARCHAR(200) = NULL,
    @CategoryId INT = NULL,
    @Status     TINYINT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT
        a.Id,
        a.Title,
        a.Summary,
        a.Body,
        a.CategoryId,
        c.Name AS CategoryName,
        a.Status,
        a.AuthorId,
        ISNULL(p.FullName, u.Email) AS AuthorName,
        a.PublishedAtUtc,
        a.CreatedAtUtc,
        a.UpdatedAtUtc
    FROM dbo.KnowledgeArticles a
    LEFT JOIN dbo.Categories c ON c.Id = a.CategoryId
    LEFT JOIN dbo.AspNetUsers u ON u.Id = a.AuthorId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = a.AuthorId
    WHERE (@CategoryId IS NULL OR a.CategoryId = @CategoryId)
      AND (@Status IS NULL OR a.Status = @Status)
      AND (
            @Search IS NULL
            OR a.Title LIKE N'%' + @Search + N'%'
            OR ISNULL(a.Summary, N'') LIKE N'%' + @Search + N'%'
            OR a.Body LIKE N'%' + @Search + N'%'
          )
    ORDER BY CASE WHEN a.Status = 1 THEN 0 ELSE 1 END, a.UpdatedAtUtc DESC, a.CreatedAtUtc DESC, a.Id DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_KnowledgeArticle_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        a.Id,
        a.Title,
        a.Summary,
        a.Body,
        a.CategoryId,
        c.Name AS CategoryName,
        a.Status,
        a.AuthorId,
        ISNULL(p.FullName, u.Email) AS AuthorName,
        a.PublishedAtUtc,
        a.CreatedAtUtc,
        a.UpdatedAtUtc
    FROM dbo.KnowledgeArticles a
    LEFT JOIN dbo.Categories c ON c.Id = a.CategoryId
    LEFT JOIN dbo.AspNetUsers u ON u.Id = a.AuthorId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = a.AuthorId
    WHERE a.Id = @Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_KnowledgeArticle_Create
    @Title      NVARCHAR(200),
    @Summary    NVARCHAR(500) = NULL,
    @Body       NVARCHAR(MAX),
    @CategoryId INT = NULL,
    @Status     TINYINT,
    @AuthorId   NVARCHAR(450) = NULL,
    @Id         INT OUTPUT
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

    IF @Status NOT IN (1, 2)
    BEGIN
        RAISERROR(N'Invalid article status.', 16, 1);
        RETURN;
    END

    IF @CategoryId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE Id = @CategoryId)
    BEGIN
        RAISERROR(N'Selected category was not found.', 16, 1);
        RETURN;
    END

    DECLARE @Now DATETIME2(7) = SYSUTCDATETIME();

    INSERT INTO dbo.KnowledgeArticles (Title, Summary, Body, CategoryId, Status, AuthorId, PublishedAtUtc, CreatedAtUtc)
    VALUES (
        LTRIM(RTRIM(@Title)),
        NULLIF(LTRIM(RTRIM(@Summary)), N''),
        LTRIM(RTRIM(@Body)),
        @CategoryId,
        @Status,
        @AuthorId,
        CASE WHEN @Status = 2 THEN @Now ELSE NULL END,
        @Now
    );

    SET @Id = CAST(SCOPE_IDENTITY() AS INT);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_KnowledgeArticle_Update
    @Id         INT,
    @Title      NVARCHAR(200),
    @Summary    NVARCHAR(500) = NULL,
    @Body       NVARCHAR(MAX),
    @CategoryId INT = NULL,
    @Status     TINYINT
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

    IF @Status NOT IN (1, 2)
    BEGIN
        RAISERROR(N'Invalid article status.', 16, 1);
        RETURN 0;
    END

    IF @CategoryId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE Id = @CategoryId)
    BEGIN
        RAISERROR(N'Selected category was not found.', 16, 1);
        RETURN 0;
    END

    DECLARE @Now DATETIME2(7) = SYSUTCDATETIME();

    UPDATE dbo.KnowledgeArticles
    SET Title = LTRIM(RTRIM(@Title)),
        Summary = NULLIF(LTRIM(RTRIM(@Summary)), N''),
        Body = LTRIM(RTRIM(@Body)),
        CategoryId = @CategoryId,
        Status = @Status,
        PublishedAtUtc = CASE
            WHEN @Status = 2 THEN ISNULL(PublishedAtUtc, @Now)
            ELSE NULL
        END,
        UpdatedAtUtc = @Now
    WHERE Id = @Id;

    RETURN @@ROWCOUNT;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_KnowledgeArticle_Delete
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM dbo.KnowledgeArticles WHERE Id = @Id;
    RETURN @@ROWCOUNT;
END
GO
