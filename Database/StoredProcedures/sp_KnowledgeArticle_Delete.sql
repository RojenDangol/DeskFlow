-- Catalog copy of dbo.sp_KnowledgeArticle_Delete
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/010_AddKnowledgeBase.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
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
