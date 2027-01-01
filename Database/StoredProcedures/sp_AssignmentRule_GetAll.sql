-- Catalog copy of dbo.sp_AssignmentRule_GetAll
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/012_AddAssignmentAndEscalationRules.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_AssignmentRule_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        r.Id,
        r.Name,
        r.CategoryId,
        c.Name AS CategoryName,
        r.Priority,
        r.AssigneeId,
        ISNULL(p.FullName, u.Email) AS AssigneeName,
        r.SortOrder,
        r.IsActive,
        r.CreatedAtUtc,
        r.UpdatedAtUtc
    FROM dbo.AssignmentRules r
    INNER JOIN dbo.AspNetUsers u ON u.Id = r.AssigneeId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = r.AssigneeId
    LEFT JOIN dbo.Categories c ON c.Id = r.CategoryId
    ORDER BY r.IsActive DESC, r.SortOrder, r.Id;
END
GO
