USE [DeskFlowDb];
GO

SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO

IF OBJECT_ID(N'dbo.TicketAuditLogs', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TicketAuditLogs
    (
        Id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_TicketAuditLogs PRIMARY KEY,
        TicketId     INT                NOT NULL,
        ActorId      NVARCHAR(450)      NULL,
        EventType    TINYINT            NOT NULL,
        Title        NVARCHAR(200)      NOT NULL,
        Details      NVARCHAR(1000)     NULL,
        CreatedAtUtc DATETIME2(7)       NOT NULL CONSTRAINT DF_TicketAuditLogs_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT FK_TicketAuditLogs_Tickets FOREIGN KEY (TicketId) REFERENCES dbo.Tickets (Id) ON DELETE CASCADE,
        CONSTRAINT FK_TicketAuditLogs_Actor FOREIGN KEY (ActorId) REFERENCES dbo.AspNetUsers (Id),
        CONSTRAINT CK_TicketAuditLogs_EventType CHECK (EventType BETWEEN 1 AND 10)
    );

    CREATE INDEX IX_TicketAuditLogs_TicketId_CreatedAtUtc ON dbo.TicketAuditLogs (TicketId, CreatedAtUtc DESC, Id DESC);
    CREATE INDEX IX_TicketAuditLogs_ActorId ON dbo.TicketAuditLogs (ActorId);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_TicketAudit_Create
    @TicketId  INT,
    @ActorId   NVARCHAR(450) = NULL,
    @EventType TINYINT,
    @Title     NVARCHAR(200),
    @Details   NVARCHAR(1000) = NULL,
    @Id        INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Tickets WHERE Id = @TicketId)
    BEGIN
        RAISERROR(N'Ticket was not found.', 16, 1);
        RETURN;
    END

    IF @ActorId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.AspNetUsers WHERE Id = @ActorId)
    BEGIN
        SET @ActorId = NULL;
    END

    INSERT INTO dbo.TicketAuditLogs (TicketId, ActorId, EventType, Title, Details)
    VALUES (@TicketId, @ActorId, @EventType, LEFT(LTRIM(RTRIM(@Title)), 200), NULLIF(LTRIM(RTRIM(@Details)), N''));

    SET @Id = CAST(SCOPE_IDENTITY() AS INT);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_TicketAudit_GetByTicket
    @TicketId        INT,
    @IncludeInternal BIT = 0
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        a.Id,
        a.TicketId,
        a.ActorId,
        ISNULL(p.FullName, u.Email) AS ActorName,
        u.Email AS ActorEmail,
        a.EventType,
        a.Title,
        a.Details,
        a.CreatedAtUtc
    FROM dbo.TicketAuditLogs a
    LEFT JOIN dbo.AspNetUsers u ON u.Id = a.ActorId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = a.ActorId
    WHERE a.TicketId = @TicketId
      AND (@IncludeInternal = 1 OR a.EventType NOT IN (5, 7))
    ORDER BY a.CreatedAtUtc DESC, a.Id DESC;
END
GO

-- Updated ticket/comment procedures to write audit events
CREATE OR ALTER PROCEDURE dbo.sp_Ticket_Create
    @Subject       NVARCHAR(200),
    @Description   NVARCHAR(MAX),
    @Priority      TINYINT,
    @CategoryId    INT = NULL,
    @RequesterId   NVARCHAR(450),
    @Id            INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.AspNetUsers WHERE Id = @RequesterId)
    BEGIN
        RAISERROR(N'Requester was not found.', 16, 1);
        RETURN;
    END

    IF @CategoryId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE Id = @CategoryId AND IsActive = 1)
    BEGIN
        RAISERROR(N'Selected category was not found or is inactive.', 16, 1);
        RETURN;
    END

    DECLARE @SlaPolicyId INT, @FirstResponseMinutes INT, @ResolutionMinutes INT;

    SELECT TOP (1)
        @SlaPolicyId = Id,
        @FirstResponseMinutes = FirstResponseMinutes,
        @ResolutionMinutes = ResolutionMinutes
    FROM dbo.SlaPolicies
    WHERE Priority = @Priority AND IsActive = 1
    ORDER BY Id;

    IF @SlaPolicyId IS NULL
    BEGIN
        RAISERROR(N'No active SLA policy is configured for this priority.', 16, 1);
        RETURN;
    END

    DECLARE @Now DATETIME2(7) = SYSUTCDATETIME();
    DECLARE @TicketNumber NVARCHAR(20) =
        N'TKT-' + RIGHT(N'000000' + CAST(NEXT VALUE FOR dbo.TicketNumberSequence AS NVARCHAR(10)), 6);

    -- Deadlines count working time on the business-hours calendar (or 24/7 when it is off).
    DECLARE @FirstResponseDueAtUtc DATETIME2(7);
    DECLARE @ResolutionDueAtUtc DATETIME2(7);

    EXEC dbo.sp_BusinessHours_AddMinutes
        @StartUtc = @Now,
        @Minutes = @FirstResponseMinutes,
        @ResultUtc = @FirstResponseDueAtUtc OUTPUT;

    EXEC dbo.sp_BusinessHours_AddMinutes
        @StartUtc = @Now,
        @Minutes = @ResolutionMinutes,
        @ResultUtc = @ResolutionDueAtUtc OUTPUT;

    INSERT INTO dbo.Tickets
    (
        TicketNumber, Subject, Description, Status, Priority, CategoryId, RequesterId,
        SlaPolicyId, FirstResponseDueAtUtc, ResolutionDueAtUtc
    )
    VALUES
    (
        @TicketNumber, @Subject, @Description, 1, @Priority, @CategoryId, @RequesterId,
        @SlaPolicyId,
        @FirstResponseDueAtUtc,
        @ResolutionDueAtUtc
    );

    SET @Id = CAST(SCOPE_IDENTITY() AS INT);

    DECLARE @RequesterName NVARCHAR(256) = (SELECT ISNULL(p.FullName, u.Email) FROM dbo.AspNetUsers u LEFT JOIN dbo.UserProfiles p ON p.UserId = u.Id WHERE u.Id = @RequesterId);
    DECLARE @PriorityLabel NVARCHAR(20) = CASE @Priority WHEN 4 THEN N'Critical' WHEN 3 THEN N'High' WHEN 2 THEN N'Medium' ELSE N'Low' END;
    DECLARE @CategoryName NVARCHAR(100) = (SELECT Name FROM dbo.Categories WHERE Id = @CategoryId);

    INSERT INTO dbo.TicketAuditLogs (TicketId, ActorId, EventType, Title, Details, CreatedAtUtc)
    VALUES (
        @Id,
        @RequesterId,
        1,
        N'Ticket created',
        LEFT(N'Priority: ' + @PriorityLabel + CASE WHEN @CategoryName IS NOT NULL THEN N' | Category: ' + @CategoryName ELSE N'' END + N' | Subject: ' + @Subject, 1000),
        @Now);

    -- Let the service desk know a new ticket is waiting to be triaged.

    INSERT INTO dbo.Notifications (UserId, TicketId, Type, Title, Message)
    SELECT
        u.Id,
        @Id,
        1,
        LEFT(N'New ' + @PriorityLabel + N' ticket ' + @TicketNumber, 160),
        LEFT(@RequesterName + N' raised a ' + @PriorityLabel + N'-priority ticket: ' + @Subject, 400)
    FROM dbo.AspNetUsers u
    WHERE u.Id <> @RequesterId
      AND EXISTS
      (
          SELECT 1
          FROM dbo.AspNetUserRoles ur
          INNER JOIN dbo.AspNetRoles r ON r.Id = ur.RoleId
          WHERE ur.UserId = u.Id AND r.NormalizedName IN (N'ADMINISTRATOR', N'AGENT')
      );
END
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

-- Ticket comment stored procedures.
-- Internal notes (IsInternal = 1) are staff-only and are filtered out in SQL when @IncludeInternal = 0.

CREATE OR ALTER PROCEDURE dbo.sp_TicketComment_Create
    @TicketId   INT,
    @AuthorId   NVARCHAR(450),
    @Body       NVARCHAR(MAX),
    @IsInternal BIT = 0,
    @Id         INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Tickets WHERE Id = @TicketId)
    BEGIN
        RAISERROR(N'Ticket was not found.', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.AspNetUsers WHERE Id = @AuthorId)
    BEGIN
        RAISERROR(N'Comment author was not found.', 16, 1);
        RETURN;
    END

    IF LEN(LTRIM(RTRIM(@Body))) = 0
    BEGIN
        RAISERROR(N'Comment cannot be empty.', 16, 1);
        RETURN;
    END

    DECLARE @AuthorIsStaff BIT =
        CASE WHEN EXISTS
        (
            SELECT 1
            FROM dbo.AspNetUserRoles ur
            INNER JOIN dbo.AspNetRoles r ON r.Id = ur.RoleId
            WHERE ur.UserId = @AuthorId AND r.NormalizedName IN (N'ADMINISTRATOR', N'AGENT')
        ) THEN 1 ELSE 0 END;

    IF @IsInternal = 1 AND @AuthorIsStaff = 0
    BEGIN
        RAISERROR(N'Only staff can add internal notes.', 16, 1);
        RETURN;
    END

    DECLARE @Now DATETIME2(7) = SYSUTCDATETIME();

    INSERT INTO dbo.TicketComments (TicketId, AuthorId, Body, IsInternal, CreatedAtUtc)
    VALUES (@TicketId, @AuthorId, LTRIM(RTRIM(@Body)), @IsInternal, @Now);

    SET @Id = CAST(SCOPE_IDENTITY() AS INT);

    DECLARE @CleanBody NVARCHAR(MAX) = REPLACE(REPLACE(LTRIM(RTRIM(@Body)), CHAR(13), N' '), CHAR(10), N' ');
    DECLARE @Snippet NVARCHAR(200) = LEFT(@CleanBody, 160) + CASE WHEN LEN(@CleanBody) > 160 THEN NCHAR(8230) ELSE N'' END;

    INSERT INTO dbo.TicketAuditLogs (TicketId, ActorId, EventType, Title, Details, CreatedAtUtc)
    VALUES (
        @TicketId,
        @AuthorId,
        CASE WHEN @IsInternal = 1 THEN 5 ELSE 4 END,
        CASE WHEN @IsInternal = 1 THEN N'Internal note added' ELSE N'Comment added' END,
        LEFT(@Snippet, 1000),
        @Now);

    -- The first public reply from staff records the ticket's first response time (used by SLA reporting).
    IF @IsInternal = 0 AND @AuthorIsStaff = 1
    BEGIN
        UPDATE dbo.Tickets
        SET FirstRespondedAtUtc = @Now,
            UpdatedAtUtc = @Now
        WHERE Id = @TicketId
          AND FirstRespondedAtUtc IS NULL;
    END

    -- Notify the other side of the conversation (never the author).
    DECLARE @TicketNumber NVARCHAR(20), @RequesterId NVARCHAR(450), @AssigneeId NVARCHAR(450);
    SELECT @TicketNumber = TicketNumber, @RequesterId = RequesterId, @AssigneeId = AssigneeId
    FROM dbo.Tickets
    WHERE Id = @TicketId;

    DECLARE @AuthorName NVARCHAR(256) = (SELECT ISNULL(p.FullName, u.Email) FROM dbo.AspNetUsers u LEFT JOIN dbo.UserProfiles p ON p.UserId = u.Id WHERE u.Id = @AuthorId);
    DECLARE @ReplyMessage NVARCHAR(400) = LEFT(@AuthorName + N': ' + @Snippet, 400);

    IF @IsInternal = 1
    BEGIN
        -- Internal notes are staff-only, so only the assignee is told about them.
        IF @AssigneeId IS NOT NULL AND @AssigneeId <> @AuthorId
        BEGIN
            INSERT INTO dbo.Notifications (UserId, TicketId, Type, Title, Message)
            VALUES (@AssigneeId, @TicketId, 3, LEFT(N'Internal note on ' + @TicketNumber, 160), @ReplyMessage);
        END
    END
    ELSE IF @AuthorIsStaff = 1
    BEGIN
        IF @RequesterId <> @AuthorId
        BEGIN
            INSERT INTO dbo.Notifications (UserId, TicketId, Type, Title, Message)
            VALUES (@RequesterId, @TicketId, 3, LEFT(N'Support replied to ' + @TicketNumber, 160), @ReplyMessage);
        END

        IF @AssigneeId IS NOT NULL AND @AssigneeId <> @AuthorId AND @AssigneeId <> @RequesterId
        BEGIN
            INSERT INTO dbo.Notifications (UserId, TicketId, Type, Title, Message)
            VALUES (@AssigneeId, @TicketId, 3, LEFT(N'New reply on ' + @TicketNumber, 160), @ReplyMessage);
        END
    END
    ELSE
    BEGIN
        IF @AssigneeId IS NOT NULL
        BEGIN
            IF @AssigneeId <> @AuthorId
            BEGIN
                INSERT INTO dbo.Notifications (UserId, TicketId, Type, Title, Message)
                VALUES (@AssigneeId, @TicketId, 3, LEFT(N'New reply on ' + @TicketNumber, 160), @ReplyMessage);
            END
        END
        ELSE
        BEGIN
            -- Nobody owns the ticket yet, so every staff member hears about the reply.
            INSERT INTO dbo.Notifications (UserId, TicketId, Type, Title, Message)
            SELECT u.Id, @TicketId, 3, LEFT(N'New reply on ' + @TicketNumber, 160), @ReplyMessage
            FROM dbo.AspNetUsers u
            WHERE u.Id <> @AuthorId
              AND EXISTS
              (
                  SELECT 1
                  FROM dbo.AspNetUserRoles ur
                  INNER JOIN dbo.AspNetRoles r ON r.Id = ur.RoleId
                  WHERE ur.UserId = u.Id AND r.NormalizedName IN (N'ADMINISTRATOR', N'AGENT')
              );
        END
    END
END
GO

-- Authors may delete their own comments; Administrators may delete any comment.

