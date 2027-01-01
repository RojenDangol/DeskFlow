-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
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

