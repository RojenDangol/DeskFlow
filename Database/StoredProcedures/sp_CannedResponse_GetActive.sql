-- Catalog copy of dbo.sp_CannedResponse_GetActive
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/009_AddCannedResponses.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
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
