-- Catalog copy of dbo.sp_AssignmentRule_FindMatch
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/012_AddAssignmentAndEscalationRules.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_AssignmentRule_FindMatch
    @CategoryId INT = NULL,
    @Priority   TINYINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP (1) r.AssigneeId
    FROM dbo.AssignmentRules r
    INNER JOIN dbo.AspNetUsers u ON u.Id = r.AssigneeId
    WHERE r.IsActive = 1
      AND (r.CategoryId IS NULL OR r.CategoryId = @CategoryId)
      AND (r.Priority IS NULL OR r.Priority = @Priority)
    ORDER BY
        CASE WHEN r.CategoryId = @CategoryId AND r.Priority = @Priority THEN 0
             WHEN r.CategoryId = @CategoryId AND r.Priority IS NULL THEN 1
             WHEN r.CategoryId IS NULL AND r.Priority = @Priority THEN 2
             ELSE 3 END,
        r.SortOrder,
        r.Id;
END
GO
