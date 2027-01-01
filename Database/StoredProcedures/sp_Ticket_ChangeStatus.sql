-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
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

    IF @Status NOT BETWEEN 1 AND 6
    BEGIN
        RAISERROR(N'Invalid ticket status.', 16, 1);
        RETURN 0;
    END

    DECLARE @TicketNumber NVARCHAR(20), @Subject NVARCHAR(200), @RequesterId NVARCHAR(450), @PreviousStatus TINYINT;

    SELECT
        @TicketNumber = TicketNumber,
        @Subject = Subject,
        @RequesterId = RequesterId,
        @PreviousStatus = Status
    FROM dbo.Tickets
    WHERE Id = @Id;

    UPDATE dbo.Tickets
    SET Status = @Status,
        ResolvedAtUtc = CASE
            WHEN @Status IN (5, 6) THEN ISNULL(ResolvedAtUtc, SYSUTCDATETIME())
            ELSE NULL
        END,
        ClosedAtUtc = CASE
            WHEN @Status = 6 THEN ISNULL(ClosedAtUtc, SYSUTCDATETIME())
            ELSE NULL
        END,
        UpdatedAtUtc = SYSUTCDATETIME()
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

        INSERT INTO dbo.TicketAuditLogs (TicketId, ActorId, EventType, Title, Details, CreatedAtUtc)
        VALUES (
            @Id,
            @ActorId,
            3,
            N'Status changed to ' + @StatusLabel,
            N'From ' + @PreviousStatusLabel + N' to ' + @StatusLabel,
            SYSUTCDATETIME());

        -- Keep the requester informed when their ticket moves to a new status.
        IF (@ActorId IS NULL OR @ActorId <> @RequesterId)
        BEGIN
            DECLARE @ActorName NVARCHAR(256) = NULL;
            IF @ActorId IS NOT NULL
                SELECT @ActorName = ISNULL(p.FullName, u.Email)
                FROM dbo.AspNetUsers u
                LEFT JOIN dbo.UserProfiles p ON p.UserId = u.Id
                WHERE u.Id = @ActorId;

            INSERT INTO dbo.Notifications (UserId, TicketId, Type, Title, Message)
            VALUES
            (
                @RequesterId,
                @Id,
                4,
                LEFT(@TicketNumber + N' is now ' + @StatusLabel, 160),
                LEFT(@Subject + CASE WHEN @ActorName IS NOT NULL THEN N' ' + NCHAR(183) + N' updated by ' + @ActorName ELSE N'' END, 400)
            );
        END
    END

    RETURN @Updated;
END
GO

