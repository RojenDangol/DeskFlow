-- Catalog copy of dbo.sp_EscalationRule_GetAll
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/012_AddAssignmentAndEscalationRules.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_EscalationRule_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        r.Id,
        r.Name,
        r.TriggerType,
        r.SlaTarget,
        r.CategoryId,
        c.Name AS CategoryName,
        r.Priority,
        r.AssignToUserId,
        ISNULL(p.FullName, u.Email) AS AssignToName,
        r.SetPriority,
        r.IsActive,
        r.CreatedAtUtc,
        r.UpdatedAtUtc
    FROM dbo.EscalationRules r
    LEFT JOIN dbo.Categories c ON c.Id = r.CategoryId
    LEFT JOIN dbo.AspNetUsers u ON u.Id = r.AssignToUserId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = r.AssignToUserId
    ORDER BY r.IsActive DESC, r.TriggerType, r.SlaTarget, r.Id;
END
GO
