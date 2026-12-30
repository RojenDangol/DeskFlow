-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_SlaDashboard_Get
    @Days          INT = NULL,
    @AtRiskMinutes INT = 60
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Now DATETIME2(7) = SYSUTCDATETIME();
    DECLARE @AtRiskUntil DATETIME2(7) = DATEADD(MINUTE, @AtRiskMinutes, @Now);
    DECLARE @From DATETIME2(7) = CASE WHEN @Days IS NULL THEN NULL ELSE DATEADD(DAY, -@Days, @Now) END;

    -- 1. Summary
    ;WITH Scoped AS
    (
        SELECT
            t.Id,
            t.TicketNumber,
            t.Subject,
            t.Status,
            t.Priority,
            t.SlaPolicyId,
            t.AssigneeId,
            ISNULL(ap.FullName, au.Email) AS AssigneeName,
            t.CreatedAtUtc,
            t.FirstResponseDueAtUtc,
            t.FirstRespondedAtUtc,
            t.ResolutionDueAtUtc,
            t.ResolvedAtUtc,
            CASE
                WHEN t.FirstRespondedAtUtc IS NOT NULL AND t.FirstRespondedAtUtc <= t.FirstResponseDueAtUtc THEN 1
                WHEN t.FirstRespondedAtUtc IS NOT NULL THEN 2
                WHEN t.ResolvedAtUtc IS NOT NULL OR t.FirstResponseDueAtUtc < @Now THEN 2
                ELSE 0
            END AS FirstResponseState,
            CASE
                WHEN t.ResolvedAtUtc IS NOT NULL AND t.ResolvedAtUtc <= t.ResolutionDueAtUtc THEN 1
                WHEN t.ResolvedAtUtc IS NOT NULL THEN 2
                WHEN t.ResolutionDueAtUtc < @Now THEN 2
                ELSE 0
            END AS ResolutionState
        FROM dbo.Tickets t
        LEFT JOIN dbo.AspNetUsers au ON au.Id = t.AssigneeId
        LEFT JOIN dbo.UserProfiles ap ON ap.UserId = t.AssigneeId
        WHERE @From IS NULL OR t.CreatedAtUtc >= @From
    )
    SELECT
        COUNT(*) AS TotalTickets,
        ISNULL(SUM(CASE WHEN s.ResolvedAtUtc IS NULL THEN 1 ELSE 0 END), 0) AS OpenTickets,
        ISNULL(SUM(CASE WHEN s.ResolvedAtUtc IS NOT NULL THEN 1 ELSE 0 END), 0) AS ResolvedTickets,
        ISNULL(SUM(CASE WHEN s.FirstResponseState = 1 THEN 1 ELSE 0 END), 0) AS FirstResponseMet,
        ISNULL(SUM(CASE WHEN s.FirstResponseState = 2 THEN 1 ELSE 0 END), 0) AS FirstResponseBreached,
        ISNULL(SUM(CASE WHEN s.ResolutionState = 1 THEN 1 ELSE 0 END), 0) AS ResolutionMet,
        ISNULL(SUM(CASE WHEN s.ResolutionState = 2 THEN 1 ELSE 0 END), 0) AS ResolutionBreached,
        ISNULL(SUM(CASE WHEN s.ResolvedAtUtc IS NULL AND s.ResolutionDueAtUtc < @Now THEN 1 ELSE 0 END), 0) AS OpenResolutionBreaches,
        ISNULL(SUM(CASE WHEN s.ResolvedAtUtc IS NULL AND s.FirstRespondedAtUtc IS NULL AND s.FirstResponseDueAtUtc < @Now THEN 1 ELSE 0 END), 0) AS OpenResponseBreaches,
        ISNULL(SUM(CASE WHEN s.ResolvedAtUtc IS NULL AND
            (
                s.ResolutionDueAtUtc < @Now
                OR (s.FirstRespondedAtUtc IS NULL AND s.FirstResponseDueAtUtc < @Now)
            ) THEN 1 ELSE 0 END), 0) AS OpenBreachedTickets,
        ISNULL(SUM(CASE WHEN s.ResolvedAtUtc IS NULL AND
            (
                (s.ResolutionDueAtUtc >= @Now AND s.ResolutionDueAtUtc <= @AtRiskUntil)
                OR (s.FirstRespondedAtUtc IS NULL AND s.FirstResponseDueAtUtc >= @Now AND s.FirstResponseDueAtUtc <= @AtRiskUntil)
            ) THEN 1 ELSE 0 END), 0) AS DueSoonTickets,
        CAST(AVG(CASE WHEN s.ResolvedAtUtc IS NOT NULL THEN DATEDIFF(SECOND, s.CreatedAtUtc, s.ResolvedAtUtc) / 60.0 END) AS DECIMAL(18, 1)) AS AvgResolutionMinutes,
        CAST(AVG(CASE WHEN s.FirstRespondedAtUtc IS NOT NULL THEN DATEDIFF(SECOND, s.CreatedAtUtc, s.FirstRespondedAtUtc) / 60.0 END) AS DECIMAL(18, 1)) AS AvgFirstResponseMinutes
    FROM Scoped s;

    -- 2. Breakdown by priority
    ;WITH Scoped AS
    (
        SELECT
            t.Id,
            t.TicketNumber,
            t.Subject,
            t.Status,
            t.Priority,
            t.SlaPolicyId,
            t.AssigneeId,
            ISNULL(ap.FullName, au.Email) AS AssigneeName,
            t.CreatedAtUtc,
            t.FirstResponseDueAtUtc,
            t.FirstRespondedAtUtc,
            t.ResolutionDueAtUtc,
            t.ResolvedAtUtc,
            CASE
                WHEN t.FirstRespondedAtUtc IS NOT NULL AND t.FirstRespondedAtUtc <= t.FirstResponseDueAtUtc THEN 1
                WHEN t.FirstRespondedAtUtc IS NOT NULL THEN 2
                WHEN t.ResolvedAtUtc IS NOT NULL OR t.FirstResponseDueAtUtc < @Now THEN 2
                ELSE 0
            END AS FirstResponseState,
            CASE
                WHEN t.ResolvedAtUtc IS NOT NULL AND t.ResolvedAtUtc <= t.ResolutionDueAtUtc THEN 1
                WHEN t.ResolvedAtUtc IS NOT NULL THEN 2
                WHEN t.ResolutionDueAtUtc < @Now THEN 2
                ELSE 0
            END AS ResolutionState
        FROM dbo.Tickets t
        LEFT JOIN dbo.AspNetUsers au ON au.Id = t.AssigneeId
        LEFT JOIN dbo.UserProfiles ap ON ap.UserId = t.AssigneeId
        WHERE @From IS NULL OR t.CreatedAtUtc >= @From
    )
    SELECT
        s.Priority,
        COUNT(*) AS Total,
        ISNULL(SUM(CASE WHEN s.ResolvedAtUtc IS NULL THEN 1 ELSE 0 END), 0) AS OpenTickets,
        ISNULL(SUM(CASE WHEN s.FirstResponseState = 1 THEN 1 ELSE 0 END), 0) AS FirstResponseMet,
        ISNULL(SUM(CASE WHEN s.FirstResponseState = 2 THEN 1 ELSE 0 END), 0) AS FirstResponseBreached,
        ISNULL(SUM(CASE WHEN s.ResolutionState = 1 THEN 1 ELSE 0 END), 0) AS ResolutionMet,
        ISNULL(SUM(CASE WHEN s.ResolutionState = 2 THEN 1 ELSE 0 END), 0) AS ResolutionBreached
    FROM Scoped s
    GROUP BY s.Priority
    ORDER BY s.Priority DESC;

    -- 3. Breakdown by SLA policy (every active policy, plus inactive policies still referenced by tickets)
    ;WITH Scoped AS
    (
        SELECT
            t.Id,
            t.TicketNumber,
            t.Subject,
            t.Status,
            t.Priority,
            t.SlaPolicyId,
            t.AssigneeId,
            ISNULL(ap.FullName, au.Email) AS AssigneeName,
            t.CreatedAtUtc,
            t.FirstResponseDueAtUtc,
            t.FirstRespondedAtUtc,
            t.ResolutionDueAtUtc,
            t.ResolvedAtUtc,
            CASE
                WHEN t.FirstRespondedAtUtc IS NOT NULL AND t.FirstRespondedAtUtc <= t.FirstResponseDueAtUtc THEN 1
                WHEN t.FirstRespondedAtUtc IS NOT NULL THEN 2
                WHEN t.ResolvedAtUtc IS NOT NULL OR t.FirstResponseDueAtUtc < @Now THEN 2
                ELSE 0
            END AS FirstResponseState,
            CASE
                WHEN t.ResolvedAtUtc IS NOT NULL AND t.ResolvedAtUtc <= t.ResolutionDueAtUtc THEN 1
                WHEN t.ResolvedAtUtc IS NOT NULL THEN 2
                WHEN t.ResolutionDueAtUtc < @Now THEN 2
                ELSE 0
            END AS ResolutionState
        FROM dbo.Tickets t
        LEFT JOIN dbo.AspNetUsers au ON au.Id = t.AssigneeId
        LEFT JOIN dbo.UserProfiles ap ON ap.UserId = t.AssigneeId
        WHERE @From IS NULL OR t.CreatedAtUtc >= @From
    )
    SELECT
        p.Id AS SlaPolicyId,
        p.Name AS PolicyName,
        p.Priority,
        p.IsActive AS IsPolicyActive,
        COUNT(s.Id) AS Total,
        ISNULL(SUM(CASE WHEN s.FirstResponseState = 1 THEN 1 ELSE 0 END), 0) AS FirstResponseMet,
        ISNULL(SUM(CASE WHEN s.FirstResponseState = 2 THEN 1 ELSE 0 END), 0) AS FirstResponseBreached,
        ISNULL(SUM(CASE WHEN s.ResolutionState = 1 THEN 1 ELSE 0 END), 0) AS ResolutionMet,
        ISNULL(SUM(CASE WHEN s.ResolutionState = 2 THEN 1 ELSE 0 END), 0) AS ResolutionBreached
    FROM dbo.SlaPolicies p
    LEFT JOIN Scoped s ON s.SlaPolicyId = p.Id
    WHERE p.IsActive = 1
       OR EXISTS (SELECT 1 FROM Scoped x WHERE x.SlaPolicyId = p.Id)
    GROUP BY p.Id, p.Name, p.Priority, p.IsActive
    ORDER BY p.Priority DESC, p.Name;

    -- 4. Open tickets past target or due within @AtRiskMinutes
    ;WITH Scoped AS
    (
        SELECT
            t.Id,
            t.TicketNumber,
            t.Subject,
            t.Status,
            t.Priority,
            t.SlaPolicyId,
            t.AssigneeId,
            ISNULL(ap.FullName, au.Email) AS AssigneeName,
            t.CreatedAtUtc,
            t.FirstResponseDueAtUtc,
            t.FirstRespondedAtUtc,
            t.ResolutionDueAtUtc,
            t.ResolvedAtUtc,
            CASE
                WHEN t.FirstRespondedAtUtc IS NOT NULL AND t.FirstRespondedAtUtc <= t.FirstResponseDueAtUtc THEN 1
                WHEN t.FirstRespondedAtUtc IS NOT NULL THEN 2
                WHEN t.ResolvedAtUtc IS NOT NULL OR t.FirstResponseDueAtUtc < @Now THEN 2
                ELSE 0
            END AS FirstResponseState,
            CASE
                WHEN t.ResolvedAtUtc IS NOT NULL AND t.ResolvedAtUtc <= t.ResolutionDueAtUtc THEN 1
                WHEN t.ResolvedAtUtc IS NOT NULL THEN 2
                WHEN t.ResolutionDueAtUtc < @Now THEN 2
                ELSE 0
            END AS ResolutionState
        FROM dbo.Tickets t
        LEFT JOIN dbo.AspNetUsers au ON au.Id = t.AssigneeId
        LEFT JOIN dbo.UserProfiles ap ON ap.UserId = t.AssigneeId
        WHERE @From IS NULL OR t.CreatedAtUtc >= @From
    )
    SELECT TOP (8)
        s.Id,
        s.TicketNumber,
        s.Subject,
        s.Priority,
        s.Status,
        s.AssigneeId,
        s.AssigneeName,
        s.FirstResponseDueAtUtc,
        s.FirstRespondedAtUtc,
        s.ResolutionDueAtUtc,
        CAST(CASE WHEN s.FirstRespondedAtUtc IS NULL AND s.FirstResponseDueAtUtc < @Now THEN 1 ELSE 0 END AS BIT) AS IsFirstResponseOverdue,
        CAST(CASE WHEN s.ResolutionDueAtUtc < @Now THEN 1 ELSE 0 END AS BIT) AS IsResolutionOverdue,
        CAST(CASE WHEN s.FirstRespondedAtUtc IS NULL AND s.FirstResponseDueAtUtc >= @Now AND s.FirstResponseDueAtUtc <= @AtRiskUntil THEN 1 ELSE 0 END AS BIT) AS IsFirstResponseDueSoon,
        CAST(CASE WHEN s.ResolutionDueAtUtc >= @Now AND s.ResolutionDueAtUtc <= @AtRiskUntil THEN 1 ELSE 0 END AS BIT) AS IsResolutionDueSoon
    FROM Scoped s
    WHERE s.ResolvedAtUtc IS NULL
      AND (
            s.ResolutionDueAtUtc <= @AtRiskUntil
         OR (s.FirstRespondedAtUtc IS NULL AND s.FirstResponseDueAtUtc <= @AtRiskUntil)
      )
    ORDER BY
        CASE WHEN (CASE WHEN s.FirstRespondedAtUtc IS NULL THEN s.FirstResponseDueAtUtc ELSE s.ResolutionDueAtUtc END) < @Now THEN 0 ELSE 1 END,
        CASE WHEN s.FirstRespondedAtUtc IS NULL THEN s.FirstResponseDueAtUtc ELSE s.ResolutionDueAtUtc END,
        s.Priority DESC,
        s.Id;

    -- 5. Recent breaches: first response and resolution, most recent breach first
    ;WITH Scoped AS
    (
        SELECT
            t.Id,
            t.TicketNumber,
            t.Subject,
            t.Status,
            t.Priority,
            t.SlaPolicyId,
            t.AssigneeId,
            ISNULL(ap.FullName, au.Email) AS AssigneeName,
            t.CreatedAtUtc,
            t.FirstResponseDueAtUtc,
            t.FirstRespondedAtUtc,
            t.ResolutionDueAtUtc,
            t.ResolvedAtUtc,
            CASE
                WHEN t.FirstRespondedAtUtc IS NOT NULL AND t.FirstRespondedAtUtc <= t.FirstResponseDueAtUtc THEN 1
                WHEN t.FirstRespondedAtUtc IS NOT NULL THEN 2
                WHEN t.ResolvedAtUtc IS NOT NULL OR t.FirstResponseDueAtUtc < @Now THEN 2
                ELSE 0
            END AS FirstResponseState,
            CASE
                WHEN t.ResolvedAtUtc IS NOT NULL AND t.ResolvedAtUtc <= t.ResolutionDueAtUtc THEN 1
                WHEN t.ResolvedAtUtc IS NOT NULL THEN 2
                WHEN t.ResolutionDueAtUtc < @Now THEN 2
                ELSE 0
            END AS ResolutionState
        FROM dbo.Tickets t
        LEFT JOIN dbo.AspNetUsers au ON au.Id = t.AssigneeId
        LEFT JOIN dbo.UserProfiles ap ON ap.UserId = t.AssigneeId
        WHERE @From IS NULL OR t.CreatedAtUtc >= @From
    )
    SELECT TOP (10)
        b.TicketId,
        b.TicketNumber,
        b.Subject,
        b.Priority,
        b.Target,
        b.DueAtUtc,
        b.ActualAtUtc,
        b.IsTicketResolved,
        CASE WHEN b.RawSecondsLate < 0 THEN 0 ELSE b.RawSecondsLate END AS SecondsLate
    FROM
    (
        SELECT
            s.Id AS TicketId,
            s.TicketNumber,
            s.Subject,
            s.Priority,
            CAST(1 AS TINYINT) AS Target,
            s.FirstResponseDueAtUtc AS DueAtUtc,
            s.FirstRespondedAtUtc AS ActualAtUtc,
            CAST(CASE WHEN s.ResolvedAtUtc IS NOT NULL THEN 1 ELSE 0 END AS BIT) AS IsTicketResolved,
            DATEDIFF(SECOND, s.FirstResponseDueAtUtc, COALESCE(s.FirstRespondedAtUtc, s.ResolvedAtUtc, @Now)) AS RawSecondsLate,
            COALESCE(s.FirstRespondedAtUtc, s.ResolvedAtUtc, s.FirstResponseDueAtUtc) AS SortAtUtc
        FROM Scoped s
        WHERE s.FirstResponseState = 2

        UNION ALL

        SELECT
            s.Id AS TicketId,
            s.TicketNumber,
            s.Subject,
            s.Priority,
            CAST(2 AS TINYINT) AS Target,
            s.ResolutionDueAtUtc AS DueAtUtc,
            s.ResolvedAtUtc AS ActualAtUtc,
            CAST(CASE WHEN s.ResolvedAtUtc IS NOT NULL THEN 1 ELSE 0 END AS BIT) AS IsTicketResolved,
            DATEDIFF(SECOND, s.ResolutionDueAtUtc, COALESCE(s.ResolvedAtUtc, @Now)) AS RawSecondsLate,
            COALESCE(s.ResolvedAtUtc, s.ResolutionDueAtUtc) AS SortAtUtc
        FROM Scoped s
        WHERE s.ResolutionState = 2
    ) b
    ORDER BY b.SortAtUtc DESC, b.Priority DESC, b.TicketId DESC, b.Target;
END
GO
