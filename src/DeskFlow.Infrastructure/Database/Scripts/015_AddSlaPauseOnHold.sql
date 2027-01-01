-- Migration: 015_AddSlaPauseOnHold
-- Purpose: pause SLA response and resolution due times while tickets are in Pending (Waiting for Customer / On-Hold) status.
-- Safe to run multiple times (idempotent guards).

USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO

IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'dbo.Tickets') AND name = N'TotalPausedMinutes')
BEGIN
    ALTER TABLE dbo.Tickets ADD TotalPausedMinutes INT NOT NULL CONSTRAINT DF_Tickets_TotalPausedMinutes DEFAULT (0);
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'dbo.Tickets') AND name = N'PendingStartedAtUtc')
BEGIN
    ALTER TABLE dbo.Tickets ADD PendingStartedAtUtc DATETIME2(7) NULL;
END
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
        t.TotalPausedMinutes,
        t.PendingStartedAtUtc,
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

CREATE OR ALTER PROCEDURE dbo.sp_Ticket_GetById
    @Id INT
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
        t.TotalPausedMinutes,
        t.PendingStartedAtUtc,
        CAST(CASE WHEN t.FirstRespondedAtUtc IS NULL AND t.ResolvedAtUtc IS NULL AND t.FirstResponseDueAtUtc < SYSUTCDATETIME() THEN 1 ELSE 0 END AS BIT) AS IsFirstResponseOverdue,
        CAST(CASE WHEN t.ResolutionDueAtUtc < SYSUTCDATETIME() AND t.ResolvedAtUtc IS NULL THEN 1 ELSE 0 END AS BIT) AS IsOverdue
    FROM dbo.Tickets t
    INNER JOIN dbo.AspNetUsers ru ON ru.Id = t.RequesterId
    LEFT JOIN dbo.UserProfiles rp ON rp.UserId = t.RequesterId
    LEFT JOIN dbo.AspNetUsers au ON au.Id = t.AssigneeId
    LEFT JOIN dbo.UserProfiles ap ON ap.UserId = t.AssigneeId
    LEFT JOIN dbo.Categories c ON c.Id = t.CategoryId
    WHERE t.Id = @Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Ticket_ChangeStatus
    @Id      INT,
    @Status  TINYINT,
    @ActorId NVARCHAR(450) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @Status NOT BETWEEN 1 AND 6
    BEGIN
        RAISERROR(N'Invalid ticket status.', 16, 1);
        RETURN 0;
    END

    DECLARE @TicketNumber NVARCHAR(20), @Subject NVARCHAR(200), @RequesterId NVARCHAR(450), @PreviousStatus TINYINT;
    DECLARE @PendingStartedAtUtc DATETIME2(7), @TotalPausedMinutes INT;
    DECLARE @FirstResponseDueAtUtc DATETIME2(7), @ResolutionDueAtUtc DATETIME2(7);

    SELECT
        @TicketNumber = TicketNumber,
        @Subject = Subject,
        @RequesterId = RequesterId,
        @PreviousStatus = Status,
        @PendingStartedAtUtc = PendingStartedAtUtc,
        @TotalPausedMinutes = TotalPausedMinutes,
        @FirstResponseDueAtUtc = FirstResponseDueAtUtc,
        @ResolutionDueAtUtc = ResolutionDueAtUtc
    FROM dbo.Tickets
    WHERE Id = @Id;

    IF @PreviousStatus IS NULL
    BEGIN
        RAISERROR(N'Ticket not found.', 16, 1);
        RETURN 0;
    END

    DECLARE @Now DATETIME2(7) = SYSUTCDATETIME();
    DECLARE @PausedToAdd INT = 0;
    DECLARE @NewPendingStartedAt DATETIME2(7) = @PendingStartedAtUtc;

    IF @Status = 4 AND @PreviousStatus <> 4
    BEGIN
        IF @PendingStartedAtUtc IS NULL
            SET @NewPendingStartedAt = @Now;
    END
    ELSE IF @PreviousStatus = 4 AND @Status <> 4
    BEGIN
        IF @PendingStartedAtUtc IS NOT NULL
        BEGIN
            SET @PausedToAdd = DATEDIFF(MINUTE, @PendingStartedAtUtc, @Now);
            IF @PausedToAdd < 0 SET @PausedToAdd = 0;
            SET @TotalPausedMinutes = @TotalPausedMinutes + @PausedToAdd;
            SET @FirstResponseDueAtUtc = DATEADD(MINUTE, @PausedToAdd, @FirstResponseDueAtUtc);
            SET @ResolutionDueAtUtc = DATEADD(MINUTE, @PausedToAdd, @ResolutionDueAtUtc);
            SET @NewPendingStartedAt = NULL;
        END
    END

    BEGIN TRY
        BEGIN TRANSACTION;

        UPDATE dbo.Tickets
        SET Status = @Status,
            PendingStartedAtUtc = @NewPendingStartedAt,
            TotalPausedMinutes = @TotalPausedMinutes,
            FirstResponseDueAtUtc = @FirstResponseDueAtUtc,
            ResolutionDueAtUtc = @ResolutionDueAtUtc,
            ResolvedAtUtc = CASE
                WHEN @Status IN (5, 6) THEN ISNULL(ResolvedAtUtc, @Now)
                ELSE NULL
            END,
            ClosedAtUtc = CASE
                WHEN @Status = 6 THEN ISNULL(ClosedAtUtc, @Now)
                ELSE NULL
            END,
            UpdatedAtUtc = @Now
        WHERE Id = @Id;

        DECLARE @Updated INT = @@ROWCOUNT;

        IF @Updated > 0 AND @PreviousStatus <> @Status
        BEGIN
            DECLARE @StatusLabel NVARCHAR(20) = CASE @Status
                WHEN 2 THEN N'Open'
                WHEN 3 THEN N'In progress'
                WHEN 4 THEN N'Pending'
                WHEN 5 THEN N'Resolved'
                WHEN 6 THEN N'Closed'
                ELSE N'New' END;
            DECLARE @PreviousStatusLabel NVARCHAR(20) = CASE @PreviousStatus
                WHEN 2 THEN N'Open'
                WHEN 3 THEN N'In progress'
                WHEN 4 THEN N'Pending'
                WHEN 5 THEN N'Resolved'
                WHEN 6 THEN N'Closed'
                ELSE N'New' END;

            DECLARE @AuditDetails NVARCHAR(500) = N'Status changed from ' + @PreviousStatusLabel + N' to ' + @StatusLabel;
            IF @PausedToAdd > 0
                SET @AuditDetails = @AuditDetails + N' (SLA paused for ' + CAST(@PausedToAdd AS NVARCHAR(20)) + N' mins)';
            ELSE IF @Status = 4
                SET @AuditDetails = @AuditDetails + N' (SLA timers paused)';

            INSERT INTO dbo.TicketAuditLogs (TicketId, ActorId, EventType, Title, Details, CreatedAtUtc)
            VALUES (
                @Id,
                @ActorId,
                3, -- StatusChanged
                N'Status changed',
                @AuditDetails,
                @Now
            );
        END

        COMMIT TRANSACTION;
        RETURN @Updated;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO
