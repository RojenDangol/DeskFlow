-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_Notification_RunSlaAlerts
    @AtRiskMinutes INT = 60
AS
BEGIN
    SET NOCOUNT ON;

    IF @AtRiskMinutes IS NULL OR @AtRiskMinutes < 1 SET @AtRiskMinutes = 60;

    DECLARE @Now DATETIME2(7) = SYSUTCDATETIME();
    DECLARE @AtRiskUntil DATETIME2(7) = DATEADD(MINUTE, @AtRiskMinutes, @Now);

    ;WITH OpenTickets AS
    (
        SELECT
            t.Id,
            t.TicketNumber,
            t.Subject,
            t.Priority,
            t.AssigneeId,
            t.FirstResponseDueAtUtc,
            t.FirstRespondedAtUtc,
            t.ResolutionDueAtUtc
        FROM dbo.Tickets t
        WHERE t.ResolvedAtUtc IS NULL
    ),
    Recipients AS
    (
        SELECT o.Id AS TicketId, o.TicketNumber, o.Subject, o.Priority, o.AssigneeId AS UserId,
               o.FirstResponseDueAtUtc, o.FirstRespondedAtUtc, o.ResolutionDueAtUtc
        FROM OpenTickets o
        WHERE o.AssigneeId IS NOT NULL

        UNION ALL

        SELECT o.Id, o.TicketNumber, o.Subject, o.Priority, u.Id,
               o.FirstResponseDueAtUtc, o.FirstRespondedAtUtc, o.ResolutionDueAtUtc
        FROM OpenTickets o
        CROSS JOIN dbo.AspNetUsers u
        WHERE o.AssigneeId IS NULL
          AND EXISTS
          (
              SELECT 1
              FROM dbo.AspNetUserRoles ur
              INNER JOIN dbo.AspNetRoles r ON r.Id = ur.RoleId
              WHERE ur.UserId = u.Id AND r.NormalizedName IN (N'ADMINISTRATOR', N'AGENT')
          )
    ),
    Alerts AS
    (
        -- First response due soon
        SELECT r.UserId, r.TicketId, CAST(5 AS TINYINT) AS Type, CAST(1 AS TINYINT) AS Target,
               r.FirstResponseDueAtUtc AS DueAtUtc, r.TicketNumber, r.Subject, r.Priority,
               N'First response due soon' AS AlertLabel
        FROM Recipients r
        WHERE r.FirstRespondedAtUtc IS NULL
          AND r.FirstResponseDueAtUtc >= @Now AND r.FirstResponseDueAtUtc <= @AtRiskUntil

        UNION ALL

        -- First response overdue
        SELECT r.UserId, r.TicketId, CAST(6 AS TINYINT), CAST(1 AS TINYINT),
               r.FirstResponseDueAtUtc, r.TicketNumber, r.Subject, r.Priority,
               N'First response overdue'
        FROM Recipients r
        WHERE r.FirstRespondedAtUtc IS NULL
          AND r.FirstResponseDueAtUtc < @Now

        UNION ALL

        -- Resolution due soon
        SELECT r.UserId, r.TicketId, CAST(5 AS TINYINT), CAST(2 AS TINYINT),
               r.ResolutionDueAtUtc, r.TicketNumber, r.Subject, r.Priority,
               N'Resolution due soon'
        FROM Recipients r
        WHERE r.ResolutionDueAtUtc >= @Now AND r.ResolutionDueAtUtc <= @AtRiskUntil

        UNION ALL

        -- Resolution overdue
        SELECT r.UserId, r.TicketId, CAST(6 AS TINYINT), CAST(2 AS TINYINT),
               r.ResolutionDueAtUtc, r.TicketNumber, r.Subject, r.Priority,
               N'Resolution overdue'
        FROM Recipients r
        WHERE r.ResolutionDueAtUtc < @Now
    )
    INSERT INTO dbo.Notifications (UserId, TicketId, Type, Title, Message, Target, DedupeKey)
    SELECT
        a.UserId,
        a.TicketId,
        a.Type,
        LEFT(a.AlertLabel + N': ' + a.TicketNumber, 160),
        LEFT(
            CASE WHEN a.Type = 5 THEN N'Due at ' ELSE N'Target passed at ' END
            + CONVERT(CHAR(5), a.DueAtUtc, 108) + N' UTC '
            + NCHAR(183) + N' '
            + CASE a.Priority WHEN 4 THEN N'Critical' WHEN 3 THEN N'High' WHEN 2 THEN N'Medium' ELSE N'Low' END + N' priority '
            + NCHAR(183) + N' ' + a.Subject,
            400),
        a.Target,
        k.DedupeKey
    FROM Alerts a
    CROSS APPLY
    (
        SELECT N'SLA:' + CAST(a.Type AS NVARCHAR(10)) + N':' + CAST(a.Target AS NVARCHAR(10))
             + N':' + CAST(a.TicketId AS NVARCHAR(10)) + N':' + a.UserId AS DedupeKey
    ) k
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dbo.Notifications n WITH (UPDLOCK, HOLDLOCK)
        WHERE n.DedupeKey = k.DedupeKey
    );

    SELECT @@ROWCOUNT AS Inserted;
END
GO
