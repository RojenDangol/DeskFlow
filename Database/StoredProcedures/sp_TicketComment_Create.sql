-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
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
