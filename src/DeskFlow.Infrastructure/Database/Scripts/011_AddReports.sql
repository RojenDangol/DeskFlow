USE [DeskFlowDb];
GO

SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO

-- Ticket/SLA report rows with CSAT metrics. Used by the Reports page and CSV export.
-- Filters are optional; NULL means "all".
CREATE OR ALTER PROCEDURE dbo.sp_Report_Tickets
    @FromUtc     DATETIME2(7) = NULL,
    @ToUtc       DATETIME2(7) = NULL,
    @Status      TINYINT = NULL,
    @Priority    TINYINT = NULL,
    @CategoryId  INT = NULL,
    @AssigneeId  NVARCHAR(450) = NULL,
    @Search      NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Now DATETIME2(7) = SYSUTCDATETIME();
    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');
    SET @AssigneeId = NULLIF(LTRIM(RTRIM(@AssigneeId)), N'');

    SELECT
        t.Id,
        t.TicketNumber,
        t.Subject,
        t.Status,
        t.Priority,
        c.Name AS CategoryName,
        ISNULL(rp.FullName, ru.Email) AS RequesterName,
        ru.Email AS RequesterEmail,
        ISNULL(ap.FullName, au.Email) AS AssigneeName,
        p.Name AS SlaPolicyName,
        t.CreatedAtUtc,
        t.FirstRespondedAtUtc,
        t.FirstResponseDueAtUtc,
        t.ResolvedAtUtc,
        t.ResolutionDueAtUtc,
        CASE
            WHEN t.FirstRespondedAtUtc IS NOT NULL AND t.FirstRespondedAtUtc <= t.FirstResponseDueAtUtc THEN CAST(1 AS BIT)
            ELSE CAST(0 AS BIT)
        END AS FirstResponseMet,
        CASE
            WHEN (t.FirstRespondedAtUtc IS NOT NULL AND t.FirstRespondedAtUtc > t.FirstResponseDueAtUtc)
              OR (t.FirstRespondedAtUtc IS NULL AND (t.ResolvedAtUtc IS NOT NULL OR t.FirstResponseDueAtUtc < @Now))
            THEN CAST(1 AS BIT)
            ELSE CAST(0 AS BIT)
        END AS FirstResponseBreached,
        CASE
            WHEN t.ResolvedAtUtc IS NOT NULL AND t.ResolvedAtUtc <= t.ResolutionDueAtUtc THEN CAST(1 AS BIT)
            ELSE CAST(0 AS BIT)
        END AS ResolutionMet,
        CASE
            WHEN (t.ResolvedAtUtc IS NOT NULL AND t.ResolvedAtUtc > t.ResolutionDueAtUtc)
              OR (t.ResolvedAtUtc IS NULL AND t.ResolutionDueAtUtc < @Now)
            THEN CAST(1 AS BIT)
            ELSE CAST(0 AS BIT)
        END AS ResolutionBreached,
        cs.Rating AS CsatRating,
        cs.Comment AS CsatComment
    FROM dbo.Tickets t
    INNER JOIN dbo.Categories c ON c.Id = t.CategoryId
    INNER JOIN dbo.AspNetUsers ru ON ru.Id = t.RequesterId
    LEFT JOIN dbo.UserProfiles rp ON rp.UserId = t.RequesterId
    LEFT JOIN dbo.AspNetUsers au ON au.Id = t.AssigneeId
    LEFT JOIN dbo.UserProfiles ap ON ap.UserId = t.AssigneeId
    LEFT JOIN dbo.SlaPolicies p ON p.Id = t.SlaPolicyId
    LEFT JOIN dbo.TicketSatisfactions cs ON cs.TicketId = t.Id
    WHERE (@FromUtc IS NULL OR t.CreatedAtUtc >= @FromUtc)
      AND (@ToUtc IS NULL OR t.CreatedAtUtc < @ToUtc)
      AND (@Status IS NULL OR t.Status = @Status)
      AND (@Priority IS NULL OR t.Priority = @Priority)
      AND (@CategoryId IS NULL OR t.CategoryId = @CategoryId)
      AND (@AssigneeId IS NULL OR t.AssigneeId = @AssigneeId)
      AND (
            @Search IS NULL
            OR t.TicketNumber LIKE N'%' + @Search + N'%'
            OR t.Subject LIKE N'%' + @Search + N'%'
            OR ru.Email LIKE N'%' + @Search + N'%'
            OR ISNULL(rp.FullName, N'') LIKE N'%' + @Search + N'%'
          )
    ORDER BY t.CreatedAtUtc DESC, t.Id DESC;
END
GO
