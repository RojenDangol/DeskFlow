-- Catalog copy of dbo.sp_KnowledgeArticle_GetManage
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/010_AddKnowledgeBase.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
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
