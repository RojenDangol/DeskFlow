-- Catalog copy of dbo.sp_KnowledgeArticle_Update
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/010_AddKnowledgeBase.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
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
