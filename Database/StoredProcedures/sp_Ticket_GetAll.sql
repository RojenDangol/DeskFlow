-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_Ticket_GetAll
    @RequesterId NVARCHAR(450) = NULL,
    @Status      TINYINT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        t.Id,
        t.TicketNumber,
        t.Subject,
        t.Description,
        t.Status,
        t.Priority,
        t.CategoryId,
        c.Name AS CategoryName,
        t.RequesterId,
        ISNULL(rp.FullName, ru.Email) AS RequesterName,
        ru.Email AS RequesterEmail,
        t.AssigneeId,
        ISNULL(ap.FullName, au.Email) AS AssigneeName,
        t.FirstResponseDueAtUtc,
        t.FirstRespondedAtUtc,
        t.ResolutionDueAtUtc,
        t.ResolvedAtUtc,
        t.ClosedAtUtc,
        t.CreatedAtUtc,
        t.UpdatedAtUtc,
        CAST(CASE WHEN t.FirstRespondedAtUtc IS NULL AND t.ResolvedAtUtc IS NULL AND t.FirstResponseDueAtUtc < SYSUTCDATETIME() THEN 1 ELSE 0 END AS BIT) AS IsFirstResponseOverdue,
        CAST(CASE WHEN t.ResolutionDueAtUtc < SYSUTCDATETIME() AND t.ResolvedAtUtc IS NULL THEN 1 ELSE 0 END AS BIT) AS IsOverdue
    FROM dbo.Tickets t
    INNER JOIN dbo.AspNetUsers ru ON ru.Id = t.RequesterId
    LEFT JOIN dbo.UserProfiles rp ON rp.UserId = t.RequesterId
    LEFT JOIN dbo.AspNetUsers au ON au.Id = t.AssigneeId
    LEFT JOIN dbo.UserProfiles ap ON ap.UserId = t.AssigneeId
    LEFT JOIN dbo.Categories c ON c.Id = t.CategoryId
    WHERE (@RequesterId IS NULL OR t.RequesterId = @RequesterId)
      AND (@Status IS NULL OR t.Status = @Status)
    ORDER BY t.CreatedAtUtc DESC;
END
GO
