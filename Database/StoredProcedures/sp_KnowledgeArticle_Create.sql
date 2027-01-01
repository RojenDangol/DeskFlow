-- Catalog copy of dbo.sp_KnowledgeArticle_Create
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/010_AddKnowledgeBase.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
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
