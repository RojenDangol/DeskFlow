-- Catalog copy of dbo.sp_Ticket_ChangeStatus
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/015_AddSlaPauseOnHold.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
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
