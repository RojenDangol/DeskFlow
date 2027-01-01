-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_Ticket_Assign
    @Id         INT,
    @AssigneeId NVARCHAR(450),
    @ActorId    NVARCHAR(450) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.AspNetUsers WHERE Id = @AssigneeId)
    BEGIN
        RAISERROR(N'Assignee was not found.', 16, 1);
        RETURN 0;
    END

    IF NOT EXISTS
    (
        SELECT 1
        FROM dbo.AspNetUserRoles ur
        INNER JOIN dbo.AspNetRoles r ON r.Id = ur.RoleId
        WHERE ur.UserId = @AssigneeId AND r.NormalizedName IN (N'ADMINISTRATOR', N'AGENT')
    )
    BEGIN
        RAISERROR(N'Assignee must be an Administrator or Agent.', 16, 1);
        RETURN 0;
    END

    DECLARE @TicketNumber NVARCHAR(20), @Subject NVARCHAR(200), @Priority TINYINT, @PreviousAssigneeId NVARCHAR(450);

    SELECT
        @TicketNumber = TicketNumber,
        @Subject = Subject,
        @Priority = Priority,
        @PreviousAssigneeId = AssigneeId
    FROM dbo.Tickets
    WHERE Id = @Id;

    UPDATE dbo.Tickets
    SET AssigneeId = @AssigneeId,
        Status = CASE WHEN Status = 1 THEN 2 ELSE Status END,
        UpdatedAtUtc = SYSUTCDATETIME()
    WHERE Id = @Id;

    DECLARE @Updated INT = @@ROWCOUNT;

    IF @Updated > 0
       AND (@PreviousAssigneeId IS NULL OR @PreviousAssigneeId <> @AssigneeId)
    BEGIN
        DECLARE @AssigneeName NVARCHAR(256) = (SELECT ISNULL(p.FullName, u.Email) FROM dbo.AspNetUsers u LEFT JOIN dbo.UserProfiles p ON p.UserId = u.Id WHERE u.Id = @AssigneeId);
        DECLARE @PreviousAssigneeName NVARCHAR(256) = NULL;
        IF @PreviousAssigneeId IS NOT NULL
            SELECT @PreviousAssigneeName = ISNULL(p.FullName, u.Email) FROM dbo.AspNetUsers u LEFT JOIN dbo.UserProfiles p ON p.UserId = u.Id WHERE u.Id = @PreviousAssigneeId;

        INSERT INTO dbo.TicketAuditLogs (TicketId, ActorId, EventType, Title, Details, CreatedAtUtc)
        VALUES (
            @Id,
            @ActorId,
            2,
            CASE WHEN @PreviousAssigneeId IS NULL THEN N'Ticket assigned' ELSE N'Ticket reassigned' END,
            LEFT(
                CASE WHEN @PreviousAssigneeName IS NULL THEN N'Assigned to ' + @AssigneeName
                     ELSE N'Assigned to ' + @AssigneeName + N' (was ' + @PreviousAssigneeName + N')' END,
                1000),
            SYSUTCDATETIME());

        -- Tell the new assignee when the ticket actually changed hands (never notify the person doing the assigning).
        IF (@ActorId IS NULL OR @ActorId <> @AssigneeId)
        BEGIN
            DECLARE @PriorityLabel NVARCHAR(20) = CASE @Priority WHEN 4 THEN N'Critical' WHEN 3 THEN N'High' WHEN 2 THEN N'Medium' ELSE N'Low' END;

            INSERT INTO dbo.Notifications (UserId, TicketId, Type, Title, Message)
            VALUES
            (
                @AssigneeId,
                @Id,
                2,
                LEFT(N'Assigned to you: ' + @TicketNumber, 160),
                LEFT(@Subject + N' ' + NCHAR(183) + N' ' + @PriorityLabel + N' priority', 400)
            );
        END
    END

    RETURN @Updated;
END
GO

