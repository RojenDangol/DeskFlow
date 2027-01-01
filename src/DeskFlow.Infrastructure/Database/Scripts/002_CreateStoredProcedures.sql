USE [DeskFlowDb];
GO

-- Required by SQL Server filtered indexes on ASP.NET Identity tables.
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO

-- Identity role seeding (stored in the database layer, not in C# code)
CREATE OR ALTER PROCEDURE dbo.sp_Identity_SeedRoles
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.AspNetRoles WHERE NormalizedName = N'ADMINISTRATOR')
        INSERT INTO dbo.AspNetRoles (Id, Name, NormalizedName, ConcurrencyStamp)
        VALUES (NEWID(), N'Administrator', N'ADMINISTRATOR', CONVERT(NVARCHAR(100), NEWID()));

    IF NOT EXISTS (SELECT 1 FROM dbo.AspNetRoles WHERE NormalizedName = N'AGENT')
        INSERT INTO dbo.AspNetRoles (Id, Name, NormalizedName, ConcurrencyStamp)
        VALUES (NEWID(), N'Agent', N'AGENT', CONVERT(NVARCHAR(100), NEWID()));

    IF NOT EXISTS (SELECT 1 FROM dbo.AspNetRoles WHERE NormalizedName = N'CUSTOMER')
        INSERT INTO dbo.AspNetRoles (Id, Name, NormalizedName, ConcurrencyStamp)
        VALUES (NEWID(), N'Customer', N'CUSTOMER', CONVERT(NVARCHAR(100), NEWID()));
END
GO

-- Assigns an existing Identity role to an existing registered user.
CREATE OR ALTER PROCEDURE dbo.sp_Identity_AssignRoleByEmail
    @Email    NVARCHAR(256),
    @RoleName NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @UserId   NVARCHAR(450);
    DECLARE @RoleId   NVARCHAR(450);
    DECLARE @NormalizedEmail NVARCHAR(256) = UPPER(@Email);
    DECLARE @NormalizedRoleName NVARCHAR(256) = UPPER(@RoleName);

    SELECT @UserId = Id FROM dbo.AspNetUsers WHERE NormalizedEmail = @NormalizedEmail;
    SELECT @RoleId = Id FROM dbo.AspNetRoles WHERE NormalizedName = @NormalizedRoleName;

    IF @UserId IS NULL OR @RoleId IS NULL
    BEGIN
        RAISERROR(N'User or role was not found.', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.AspNetUserRoles WHERE UserId = @UserId AND RoleId = @RoleId)
        INSERT INTO dbo.AspNetUserRoles (UserId, RoleId)
        VALUES (@UserId, @RoleId);
END
GO

-- Category CRUD stored procedures
CREATE OR ALTER PROCEDURE dbo.sp_Category_GetAll
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Id, Name, Description, IsActive, CreatedAtUtc, UpdatedAtUtc
    FROM dbo.Categories
    ORDER BY Name;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Category_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Id, Name, Description, IsActive, CreatedAtUtc, UpdatedAtUtc
    FROM dbo.Categories
    WHERE Id = @Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Category_Create
    @Name        NVARCHAR(100),
    @Description NVARCHAR(500) = NULL,
    @Id          INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.Categories (Name, Description, IsActive)
    VALUES (@Name, @Description, 1);

    SET @Id = CAST(SCOPE_IDENTITY() AS INT);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Category_Update
    @Id          INT,
    @Name        NVARCHAR(100),
    @Description NVARCHAR(500) = NULL,
    @IsActive    BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.Categories
    SET Name = @Name,
        Description = @Description,
        IsActive = @IsActive,
        UpdatedAtUtc = SYSUTCDATETIME()
    WHERE Id = @Id;

    RETURN @@ROWCOUNT;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Category_Deactivate
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.Categories
    SET IsActive = 0,
        UpdatedAtUtc = SYSUTCDATETIME()
    WHERE Id = @Id;

    RETURN @@ROWCOUNT;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Category_Seed
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE Name = N'Hardware')
        INSERT INTO dbo.Categories (Name, Description, IsActive)
        VALUES (N'Hardware', N'Hardware and device related issues', 1);

    IF NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE Name = N'Software')
        INSERT INTO dbo.Categories (Name, Description, IsActive)
        VALUES (N'Software', N'Application and software related issues', 1);

    IF NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE Name = N'Network')
        INSERT INTO dbo.Categories (Name, Description, IsActive)
        VALUES (N'Network', N'Connectivity and network related issues', 1);
END
GO

-- User profile stored procedures (profiles are linked to AspNetUsers)
CREATE OR ALTER PROCEDURE dbo.sp_UserProfile_GetAll
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        u.Id AS UserId,
        u.Email,
        ISNULL(p.FullName, N'') AS FullName,
        p.Department,
        p.JobTitle,
        ISNULL(p.IsActive, 1) AS IsActive,
        p.CreatedAtUtc,
        p.UpdatedAtUtc,
        ISNULL(STRING_AGG(r.Name, N', '), N'') AS Roles
    FROM dbo.AspNetUsers u
    LEFT JOIN dbo.UserProfiles p ON p.UserId = u.Id
    LEFT JOIN dbo.AspNetUserRoles ur ON ur.UserId = u.Id
    LEFT JOIN dbo.AspNetRoles r ON r.Id = ur.RoleId
    GROUP BY u.Id, u.Email, p.FullName, p.Department, p.JobTitle, p.IsActive, p.CreatedAtUtc, p.UpdatedAtUtc
    ORDER BY ISNULL(p.FullName, u.Email);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_UserProfile_GetByUserId
    @UserId NVARCHAR(450)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        u.Id AS UserId,
        u.Email,
        ISNULL(p.FullName, N'') AS FullName,
        p.Department,
        p.JobTitle,
        ISNULL(p.IsActive, 1) AS IsActive,
        p.CreatedAtUtc,
        p.UpdatedAtUtc,
        (SELECT ISNULL(STRING_AGG(r.Name, N', '), N'')
         FROM dbo.AspNetUserRoles ur
         INNER JOIN dbo.AspNetRoles r ON r.Id = ur.RoleId
         WHERE ur.UserId = u.Id) AS Roles
    FROM dbo.AspNetUsers u
    LEFT JOIN dbo.UserProfiles p ON p.UserId = u.Id
    WHERE u.Id = @UserId;
END
GO

-- Administrator upsert of a user's profile.
CREATE OR ALTER PROCEDURE dbo.sp_UserProfile_Save
    @UserId     NVARCHAR(450),
    @FullName   NVARCHAR(200),
    @Department NVARCHAR(100) = NULL,
    @JobTitle   NVARCHAR(100) = NULL,
    @IsActive   BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.AspNetUsers WHERE Id = @UserId)
    BEGIN
        RAISERROR(N'User was not found.', 16, 1);
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.UserProfiles WHERE UserId = @UserId)
    BEGIN
        UPDATE dbo.UserProfiles
        SET FullName = @FullName,
            Department = @Department,
            JobTitle = @JobTitle,
            IsActive = @IsActive,
            UpdatedAtUtc = SYSUTCDATETIME()
        WHERE UserId = @UserId;
    END
    ELSE
    BEGIN
        INSERT INTO dbo.UserProfiles (UserId, FullName, Department, JobTitle, IsActive)
        VALUES (@UserId, @FullName, @Department, @JobTitle, @IsActive);
    END
END
GO

-- Self-service update: a user can edit their own name/department/title, never IsActive.
CREATE OR ALTER PROCEDURE dbo.sp_UserProfile_UpdateSelf
    @UserId     NVARCHAR(450),
    @FullName   NVARCHAR(200),
    @Department NVARCHAR(100) = NULL,
    @JobTitle   NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.AspNetUsers WHERE Id = @UserId)
    BEGIN
        RAISERROR(N'User was not found.', 16, 1);
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.UserProfiles WHERE UserId = @UserId)
    BEGIN
        UPDATE dbo.UserProfiles
        SET FullName = @FullName,
            Department = @Department,
            JobTitle = @JobTitle,
            UpdatedAtUtc = SYSUTCDATETIME()
        WHERE UserId = @UserId;
    END
    ELSE
    BEGIN
        INSERT INTO dbo.UserProfiles (UserId, FullName, Department, JobTitle, IsActive)
        VALUES (@UserId, @FullName, @Department, @JobTitle, 1);
    END
END
GO

-- SLA policy stored procedures (Priority: 1 = Low, 2 = Medium, 3 = High, 4 = Critical)
CREATE OR ALTER PROCEDURE dbo.sp_SlaPolicy_GetAll
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Id, Name, Priority, FirstResponseMinutes, ResolutionMinutes, IsActive, CreatedAtUtc, UpdatedAtUtc
    FROM dbo.SlaPolicies
    ORDER BY Priority, Name;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_SlaPolicy_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Id, Name, Priority, FirstResponseMinutes, ResolutionMinutes, IsActive, CreatedAtUtc, UpdatedAtUtc
    FROM dbo.SlaPolicies
    WHERE Id = @Id;
END
GO

-- Used when creating a ticket to resolve its response/resolution targets.
CREATE OR ALTER PROCEDURE dbo.sp_SlaPolicy_GetActiveByPriority
    @Priority TINYINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP (1) Id, Name, Priority, FirstResponseMinutes, ResolutionMinutes, IsActive, CreatedAtUtc, UpdatedAtUtc
    FROM dbo.SlaPolicies
    WHERE Priority = @Priority AND IsActive = 1
    ORDER BY Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_SlaPolicy_Create
    @Name                 NVARCHAR(100),
    @Priority             TINYINT,
    @FirstResponseMinutes INT,
    @ResolutionMinutes    INT,
    @IsActive             BIT = 1,
    @Id                   INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.SlaPolicies WHERE Name = @Name)
    BEGIN
        RAISERROR(N'An SLA policy with this name already exists.', 16, 1);
        RETURN;
    END

    IF @IsActive = 1 AND EXISTS (SELECT 1 FROM dbo.SlaPolicies WHERE Priority = @Priority AND IsActive = 1)
    BEGIN
        RAISERROR(N'An active SLA policy for this priority already exists.', 16, 1);
        RETURN;
    END

    INSERT INTO dbo.SlaPolicies (Name, Priority, FirstResponseMinutes, ResolutionMinutes, IsActive)
    VALUES (@Name, @Priority, @FirstResponseMinutes, @ResolutionMinutes, @IsActive);

    SET @Id = CAST(SCOPE_IDENTITY() AS INT);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_SlaPolicy_Update
    @Id                   INT,
    @Name                 NVARCHAR(100),
    @Priority             TINYINT,
    @FirstResponseMinutes INT,
    @ResolutionMinutes    INT,
    @IsActive             BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.SlaPolicies WHERE Name = @Name AND Id <> @Id)
    BEGIN
        RAISERROR(N'An SLA policy with this name already exists.', 16, 1);
        RETURN 0;
    END

    IF @IsActive = 1 AND EXISTS (SELECT 1 FROM dbo.SlaPolicies WHERE Priority = @Priority AND IsActive = 1 AND Id <> @Id)
    BEGIN
        RAISERROR(N'An active SLA policy for this priority already exists.', 16, 1);
        RETURN 0;
    END

    UPDATE dbo.SlaPolicies
    SET Name = @Name,
        Priority = @Priority,
        FirstResponseMinutes = @FirstResponseMinutes,
        ResolutionMinutes = @ResolutionMinutes,
        IsActive = @IsActive,
        UpdatedAtUtc = SYSUTCDATETIME()
    WHERE Id = @Id;

    RETURN @@ROWCOUNT;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_SlaPolicy_Deactivate
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.SlaPolicies
    SET IsActive = 0,
        UpdatedAtUtc = SYSUTCDATETIME()
    WHERE Id = @Id;

    RETURN @@ROWCOUNT;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_SlaPolicy_Seed
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.SlaPolicies WHERE Priority = 1)
        INSERT INTO dbo.SlaPolicies (Name, Priority, FirstResponseMinutes, ResolutionMinutes, IsActive)
        VALUES (N'Low Priority SLA', 1, 480, 2880, 1);

    IF NOT EXISTS (SELECT 1 FROM dbo.SlaPolicies WHERE Priority = 2)
        INSERT INTO dbo.SlaPolicies (Name, Priority, FirstResponseMinutes, ResolutionMinutes, IsActive)
        VALUES (N'Medium Priority SLA', 2, 240, 1440, 1);

    IF NOT EXISTS (SELECT 1 FROM dbo.SlaPolicies WHERE Priority = 3)
        INSERT INTO dbo.SlaPolicies (Name, Priority, FirstResponseMinutes, ResolutionMinutes, IsActive)
        VALUES (N'High Priority SLA', 3, 60, 480, 1);

    IF NOT EXISTS (SELECT 1 FROM dbo.SlaPolicies WHERE Priority = 4)
        INSERT INTO dbo.SlaPolicies (Name, Priority, FirstResponseMinutes, ResolutionMinutes, IsActive)
        VALUES (N'Critical Priority SLA', 4, 15, 240, 1);
END
GO

-- Business-hours deadline helper. Adds working minutes to a UTC instant; the
-- window is clamped to [start, end) on working days and skipped entirely on
-- closed days and holidays. Falls back to plain calendar minutes when business
-- hours are off, the time zone is unknown or no working day is configured.
CREATE OR ALTER PROCEDURE dbo.sp_BusinessHours_AddMinutes
    @StartUtc  DATETIME2(7),
    @Minutes   INT,
    @ResultUtc DATETIME2(7) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF @StartUtc IS NULL
    BEGIN
        SET @ResultUtc = NULL;
        RETURN;
    END

    IF @Minutes IS NULL OR @Minutes <= 0
    BEGIN
        SET @ResultUtc = @StartUtc;
        RETURN;
    END

    DECLARE @Enabled BIT = 0;
    DECLARE @TimeZoneId NVARCHAR(100) = N'UTC';

    SELECT @Enabled = IsEnabled, @TimeZoneId = TimeZoneId
    FROM dbo.BusinessHoursSettings
    WHERE Id = 1;

    IF @Enabled = 1
       AND EXISTS (SELECT 1 FROM sys.time_zone_info WHERE name = @TimeZoneId)
       AND EXISTS (SELECT 1 FROM dbo.BusinessHours WHERE IsWorkingDay = 1 AND StartTime < EndTime)
    BEGIN
        -- Anchor the UTC instant first: AT TIME ZONE on a bare datetime2 would
        -- treat it as wall time in the target zone rather than as UTC.
        DECLARE @Local DATETIME2(7) = CAST((@StartUtc AT TIME ZONE 'UTC') AT TIME ZONE @TimeZoneId AS DATETIME2(7));
        DECLARE @RemainingSeconds BIGINT = CAST(@Minutes AS BIGINT) * 60;
        DECLARE @Day DATE = CAST(@Local AS DATE);
        DECLARE @LocalDue DATETIME2(7) = NULL;
        DECLARE @IsFirstDay BIT = 1;
        DECLARE @Guard INT = 0;
        DECLARE @DayOfWeek INT;
        DECLARE @WindowStart TIME(0);
        DECLARE @WindowEnd TIME(0);
        DECLARE @OpenAt DATETIME2(7);
        DECLARE @CloseAt DATETIME2(7);
        DECLARE @Cursor DATETIME2(7);
        DECLARE @AvailableSeconds BIGINT;

        WHILE @RemainingSeconds > 0 AND @Guard < 20000
        BEGIN
            SET @Guard += 1;

            -- 1900-01-07 was a Sunday, so this is independent of DATEFIRST.
            SET @DayOfWeek = (DATEDIFF(DAY, CAST('19000107' AS DATE), @Day) % 7 + 7) % 7;
            SET @WindowStart = NULL;
            SET @WindowEnd = NULL;

            IF NOT EXISTS (SELECT 1 FROM dbo.BusinessHolidays WHERE HolidayDate = @Day)
            BEGIN
                SELECT @WindowStart = StartTime, @WindowEnd = EndTime
                FROM dbo.BusinessHours
                WHERE DayOfWeek = @DayOfWeek
                  AND IsWorkingDay = 1
                  AND StartTime < EndTime;
            END

            IF @WindowStart IS NOT NULL AND @WindowEnd IS NOT NULL
            BEGIN
                SET @OpenAt = DATEADD(SECOND, DATEDIFF(SECOND, CAST('00:00:00' AS TIME(0)), @WindowStart), CAST(@Day AS DATETIME2(7)));
                SET @CloseAt = DATEADD(SECOND, DATEDIFF(SECOND, CAST('00:00:00' AS TIME(0)), @WindowEnd), CAST(@Day AS DATETIME2(7)));
                SET @Cursor = CASE WHEN @IsFirstDay = 1 AND @Local > @OpenAt THEN @Local ELSE @OpenAt END;

                IF @Cursor < @CloseAt
                BEGIN
                    SET @AvailableSeconds = DATEDIFF_BIG(SECOND, @Cursor, @CloseAt);

                    IF @RemainingSeconds <= @AvailableSeconds
                    BEGIN
                        SET @LocalDue = DATEADD(SECOND, CAST(@RemainingSeconds AS INT), @Cursor);
                        SET @RemainingSeconds = 0;
                        BREAK;
                    END

                    SET @RemainingSeconds -= @AvailableSeconds;
                END
            END

            SET @IsFirstDay = 0;
            SET @Day = DATEADD(DAY, 1, @Day);
        END

        IF @LocalDue IS NULL
        BEGIN
            -- Safety net only: a configured working day always terminates the loop.
            SET @LocalDue = DATEADD(SECOND, CAST(@RemainingSeconds AS INT), @Local);
        END

        SET @ResultUtc = CAST((@LocalDue AT TIME ZONE @TimeZoneId) AT TIME ZONE 'UTC' AS DATETIME2(7));
        RETURN;
    END

    SET @ResultUtc = DATEADD(MINUTE, @Minutes, @StartUtc);
END
GO

-- Ticket stored procedures
-- Status: 1 = New, 2 = Open, 3 = InProgress, 4 = Pending, 5 = Resolved, 6 = Closed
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

CREATE OR ALTER PROCEDURE dbo.sp_Ticket_GetAssignableAgents
AS
BEGIN
    SET NOCOUNT ON;

    SELECT DISTINCT
        u.Id AS UserId,
        ISNULL(p.FullName, u.Email) AS DisplayName,
        u.Email
    FROM dbo.AspNetUsers u
    INNER JOIN dbo.AspNetUserRoles ur ON ur.UserId = u.Id
    INNER JOIN dbo.AspNetRoles r ON r.Id = ur.RoleId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = u.Id
    WHERE r.NormalizedName IN (N'ADMINISTRATOR', N'AGENT')
    ORDER BY DisplayName;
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
CREATE OR ALTER PROCEDURE dbo.sp_TicketComment_GetByTicket
    @TicketId        INT,
    @IncludeInternal BIT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        c.Id,
        c.TicketId,
        c.AuthorId,
        ISNULL(p.FullName, u.Email) AS AuthorName,
        u.Email AS AuthorEmail,
        c.Body,
        c.IsInternal,
        c.CreatedAtUtc,
        c.UpdatedAtUtc
    FROM dbo.TicketComments c
    INNER JOIN dbo.AspNetUsers u ON u.Id = c.AuthorId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = c.AuthorId
    WHERE c.TicketId = @TicketId
      AND (@IncludeInternal = 1 OR c.IsInternal = 0)
    ORDER BY c.CreatedAtUtc, c.Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_TicketComment_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        c.Id,
        c.TicketId,
        c.AuthorId,
        ISNULL(p.FullName, u.Email) AS AuthorName,
        u.Email AS AuthorEmail,
        c.Body,
        c.IsInternal,
        c.CreatedAtUtc,
        c.UpdatedAtUtc
    FROM dbo.TicketComments c
    INNER JOIN dbo.AspNetUsers u ON u.Id = c.AuthorId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = c.AuthorId
    WHERE c.Id = @Id;
END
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

-- Authors may delete their own comments; Administrators may delete any comment.
CREATE OR ALTER PROCEDURE dbo.sp_TicketComment_Delete
    @Id      INT,
    @UserId  NVARCHAR(450),
    @IsAdmin BIT = 0
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM dbo.TicketComments
    WHERE Id = @Id
      AND (AuthorId = @UserId OR @IsAdmin = 1);

    RETURN @@ROWCOUNT;
END
GO

-- Ticket attachment stored procedures (metadata only; file bytes live in attachment storage).
CREATE OR ALTER PROCEDURE dbo.sp_TicketAttachment_GetByTicket
    @TicketId INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        a.Id,
        a.TicketId,
        a.UploadedById,
        ISNULL(p.FullName, u.Email) AS UploadedByName,
        a.FileName,
        a.StoredFileName,
        a.ContentType,
        a.FileSizeBytes,
        a.CreatedAtUtc
    FROM dbo.TicketAttachments a
    INNER JOIN dbo.AspNetUsers u ON u.Id = a.UploadedById
    LEFT JOIN dbo.UserProfiles p ON p.UserId = a.UploadedById
    WHERE a.TicketId = @TicketId
    ORDER BY a.CreatedAtUtc, a.Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_TicketAttachment_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        a.Id,
        a.TicketId,
        a.UploadedById,
        ISNULL(p.FullName, u.Email) AS UploadedByName,
        a.FileName,
        a.StoredFileName,
        a.ContentType,
        a.FileSizeBytes,
        a.CreatedAtUtc
    FROM dbo.TicketAttachments a
    INNER JOIN dbo.AspNetUsers u ON u.Id = a.UploadedById
    LEFT JOIN dbo.UserProfiles p ON p.UserId = a.UploadedById
    WHERE a.Id = @Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_TicketAttachment_Create
    @TicketId       INT,
    @UploadedById   NVARCHAR(450),
    @FileName       NVARCHAR(255),
    @StoredFileName NVARCHAR(100),
    @ContentType    NVARCHAR(100),
    @FileSizeBytes  BIGINT,
    @Id             INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Tickets WHERE Id = @TicketId)
    BEGIN
        RAISERROR(N'Ticket was not found.', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.AspNetUsers WHERE Id = @UploadedById)
    BEGIN
        RAISERROR(N'Uploader was not found.', 16, 1);
        RETURN;
    END

    INSERT INTO dbo.TicketAttachments (TicketId, UploadedById, FileName, StoredFileName, ContentType, FileSizeBytes)
    VALUES (@TicketId, @UploadedById, @FileName, @StoredFileName, @ContentType, @FileSizeBytes);

    SET @Id = CAST(SCOPE_IDENTITY() AS INT);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_TicketAttachment_Delete
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM dbo.TicketAttachments WHERE Id = @Id;

    RETURN @@ROWCOUNT;
END
GO

-- ============================================================================
-- SLA Dashboard
--
-- Scope: tickets created within the last @Days days (NULL = all time).
-- First response is recorded when staff (Administrator/Agent) post the first
-- public reply on a ticket. Internal notes do not count.
--
-- First response state (per ticket):
--   1 = met      : FirstRespondedAtUtc <= FirstResponseDueAtUtc
--   2 = breached : replied late, or no reply and (due time passed or ticket resolved)
--   0 = waiting  : no reply yet, due time not passed, ticket not resolved
-- Resolution state (per ticket):
--   1 = met      : ResolvedAtUtc <= ResolutionDueAtUtc
--   2 = breached : resolved late, or unresolved and ResolutionDueAtUtc passed
--   0 = running  : unresolved and still within the target
--
-- Result sets:
--   1. Summary row
--   2. Breakdown by priority
--   3. Breakdown by SLA policy
--   4. Tickets needing attention (open, past target or due within @AtRiskMinutes)
--   5. Recent breaches (first response and resolution), most recent first
-- ============================================================================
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

-- ============================================================================
-- Notifications
--
-- In-app notifications are written by the ticket stored procedures (new
-- ticket, assignment, replies, status changes) and by sp_Notification_RunSlaAlerts,
-- which a background worker calls on a schedule for at-risk and breached targets.
-- Ticket types (Notifications.Type):
--   1 = ticket created    2 = ticket assigned   3 = reply / internal note
--   4 = status changed    5 = SLA at risk       6 = SLA breached
-- SLA alerts carry Target (1 = first response, 2 = resolution) and a DedupeKey
-- so the same alert is never written twice for the same person and ticket.
-- ============================================================================
CREATE OR ALTER PROCEDURE dbo.sp_Notification_GetForUser
    @UserId     NVARCHAR(450),
    @Take       INT = 20,
    @UnreadOnly BIT = 0
AS
BEGIN
    SET NOCOUNT ON;

    IF @Take IS NULL OR @Take < 1 SET @Take = 20;
    IF @Take > 100 SET @Take = 100;

    SELECT TOP (@Take)
        n.Id,
        n.UserId,
        n.TicketId,
        t.TicketNumber,
        t.Subject AS TicketSubject,
        n.Type,
        n.Title,
        n.Message,
        n.Target,
        n.IsRead,
        n.ReadAtUtc,
        n.CreatedAtUtc
    FROM dbo.Notifications n
    LEFT JOIN dbo.Tickets t ON t.Id = n.TicketId
    WHERE n.UserId = @UserId
      AND (@UnreadOnly = 0 OR n.IsRead = 0)
    ORDER BY n.CreatedAtUtc DESC, n.Id DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Notification_GetUnreadCount
    @UserId NVARCHAR(450)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT COUNT(*) AS UnreadCount
    FROM dbo.Notifications
    WHERE UserId = @UserId
      AND IsRead = 0;
END
GO

-- Marks one notification as read and returns its ticket id (0 when the
-- notification is not linked to a ticket). Returns no row when the id does
-- not exist or belongs to another user.
CREATE OR ALTER PROCEDURE dbo.sp_Notification_MarkRead
    @Id     INT,
    @UserId NVARCHAR(450)
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.Notifications
    SET IsRead = 1,
        ReadAtUtc = ISNULL(ReadAtUtc, SYSUTCDATETIME())
    WHERE Id = @Id
      AND UserId = @UserId
      AND IsRead = 0;

    SELECT ISNULL(TicketId, 0) AS TicketId
    FROM dbo.Notifications
    WHERE Id = @Id
      AND UserId = @UserId;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Notification_MarkAllRead
    @UserId NVARCHAR(450)
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.Notifications
    SET IsRead = 1,
        ReadAtUtc = SYSUTCDATETIME()
    WHERE UserId = @UserId
      AND IsRead = 0;

    RETURN @@ROWCOUNT;
END
GO

-- Creates the SLA notifications that are due right now:
--   * at risk  (Type 5): an open target falls within the next @AtRiskMinutes
--   * breached (Type 6): an open target is already past its due time
-- The assignee is alerted; unassigned tickets alert every staff member.
-- Returns one row: Inserted = number of new notifications written.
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

-- ============================================================================
-- Business hours
--
-- SLA deadlines count working time from the weekly schedule, holidays and
-- time zone below. sp_BusinessHours_AddMinutes adds working minutes to a UTC
-- instant (round-the-clock when the calendar is off or has no working day).
-- sp_Ticket_Create uses it for new tickets and
-- sp_BusinessHours_RecalculateOpenTickets re-applies it to open tickets.
--
-- DayOfWeek: 0 = Sunday ... 6 = Saturday.
-- ============================================================================
CREATE OR ALTER PROCEDURE dbo.sp_BusinessHours_GetSettings
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.BusinessHoursSettings WHERE Id = 1)
    BEGIN
        SELECT Id, IsEnabled, TimeZoneId, UpdatedAtUtc
        FROM dbo.BusinessHoursSettings
        WHERE Id = 1;
    END
    ELSE
    BEGIN
        SELECT CAST(1 AS TINYINT) AS Id,
               CAST(0 AS BIT) AS IsEnabled,
               CAST(N'UTC' AS NVARCHAR(100)) AS TimeZoneId,
               CAST(NULL AS DATETIME2(7)) AS UpdatedAtUtc;
    END
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_BusinessHours_SaveSettings
    @IsEnabled  BIT,
    @TimeZoneId NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;

    SET @TimeZoneId = LTRIM(RTRIM(ISNULL(@TimeZoneId, N'')));

    IF @TimeZoneId = N''
    BEGIN
        RAISERROR(N'A time zone is required.', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM sys.time_zone_info WHERE name = @TimeZoneId)
    BEGIN
        RAISERROR(N'Unknown time zone.', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.BusinessHoursSettings WHERE Id = 1)
    BEGIN
        INSERT INTO dbo.BusinessHoursSettings (Id, IsEnabled, TimeZoneId, UpdatedAtUtc)
        VALUES (1, ISNULL(@IsEnabled, 0), @TimeZoneId, SYSUTCDATETIME());
    END
    ELSE
    BEGIN
        UPDATE dbo.BusinessHoursSettings
        SET IsEnabled = ISNULL(@IsEnabled, 0),
            TimeZoneId = @TimeZoneId,
            UpdatedAtUtc = SYSUTCDATETIME()
        WHERE Id = 1;
    END
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_BusinessHours_GetWeek
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        d.DayOfWeek,
        CAST(CASE WHEN h.IsWorkingDay = 1 THEN 1 ELSE 0 END AS BIT) AS IsWorkingDay,
        CASE WHEN h.IsWorkingDay = 1 THEN h.StartTime END AS StartTime,
        CASE WHEN h.IsWorkingDay = 1 THEN h.EndTime END AS EndTime
    FROM (VALUES (0), (1), (2), (3), (4), (5), (6)) d (DayOfWeek)
    LEFT JOIN dbo.BusinessHours h ON h.DayOfWeek = d.DayOfWeek
    ORDER BY d.DayOfWeek;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_BusinessHours_SaveDay
    @DayOfWeek    TINYINT,
    @IsWorkingDay BIT,
    @StartTime    TIME(0) = NULL,
    @EndTime      TIME(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @DayOfWeek IS NULL OR @DayOfWeek < 0 OR @DayOfWeek > 6
    BEGIN
        RAISERROR(N'Day of week must be between 0 (Sunday) and 6 (Saturday).', 16, 1);
        RETURN;
    END

    SET @IsWorkingDay = ISNULL(@IsWorkingDay, 0);

    IF @IsWorkingDay = 1
    BEGIN
        IF @StartTime IS NULL OR @EndTime IS NULL
        BEGIN
            RAISERROR(N'Working days need a start and end time.', 16, 1);
            RETURN;
        END

        IF @StartTime >= @EndTime
        BEGIN
            RAISERROR(N'End time must be after start time.', 16, 1);
            RETURN;
        END
    END
    ELSE
    BEGIN
        SET @StartTime = NULL;
        SET @EndTime = NULL;
    END

    IF EXISTS (SELECT 1 FROM dbo.BusinessHours WHERE DayOfWeek = @DayOfWeek)
    BEGIN
        UPDATE dbo.BusinessHours
        SET IsWorkingDay = @IsWorkingDay,
            StartTime = @StartTime,
            EndTime = @EndTime,
            UpdatedAtUtc = SYSUTCDATETIME()
        WHERE DayOfWeek = @DayOfWeek;

        RETURN @@ROWCOUNT;
    END

    INSERT INTO dbo.BusinessHours (DayOfWeek, IsWorkingDay, StartTime, EndTime)
    VALUES (@DayOfWeek, @IsWorkingDay, @StartTime, @EndTime);

    RETURN @@ROWCOUNT;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_BusinessHours_GetTimeZones
AS
BEGIN
    SET NOCOUNT ON;

    SELECT name AS TimeZoneId, current_utc_offset AS UtcOffset
    FROM sys.time_zone_info
    ORDER BY name;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_BusinessHours_GetHolidays
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Id, HolidayDate, Name, CreatedAtUtc
    FROM dbo.BusinessHolidays
    ORDER BY HolidayDate, Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_BusinessHoliday_Create
    @HolidayDate DATE,
    @Name        NVARCHAR(120),
    @Id          INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    SET @Name = LTRIM(RTRIM(ISNULL(@Name, N'')));

    IF @HolidayDate IS NULL
    BEGIN
        RAISERROR(N'A holiday date is required.', 16, 1);
        RETURN;
    END

    IF @Name = N''
    BEGIN
        RAISERROR(N'A holiday name is required.', 16, 1);
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.BusinessHolidays WHERE HolidayDate = @HolidayDate)
    BEGIN
        RAISERROR(N'A holiday already exists on this date.', 16, 1);
        RETURN;
    END

    INSERT INTO dbo.BusinessHolidays (HolidayDate, Name)
    VALUES (@HolidayDate, @Name);

    SET @Id = CAST(SCOPE_IDENTITY() AS INT);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_BusinessHoliday_Delete
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM dbo.BusinessHolidays
    WHERE Id = @Id;

    RETURN @@ROWCOUNT;
END
GO

-- Recalculates the due dates of every open ticket from its creation time and
-- the minutes on the ticket's SLA policy, using the current business hours.
-- Returns Updated = number of tickets whose due dates changed.
CREATE OR ALTER PROCEDURE dbo.sp_BusinessHours_RecalculateOpenTickets
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @OpenTickets TABLE
    (
        Id                   INT           NOT NULL PRIMARY KEY,
        CreatedAtUtc         DATETIME2(7)  NOT NULL,
        FirstResponseMinutes INT           NOT NULL,
        ResolutionMinutes    INT           NOT NULL
    );

    INSERT INTO @OpenTickets (Id, CreatedAtUtc, FirstResponseMinutes, ResolutionMinutes)
    SELECT t.Id, t.CreatedAtUtc, p.FirstResponseMinutes, p.ResolutionMinutes
    FROM dbo.Tickets t
    INNER JOIN dbo.SlaPolicies p ON p.Id = t.SlaPolicyId
    WHERE t.ResolvedAtUtc IS NULL;

    DECLARE @Id INT;
    DECLARE @CreatedAtUtc DATETIME2(7);
    DECLARE @FirstResponseMinutes INT;
    DECLARE @ResolutionMinutes INT;
    DECLARE @FirstResponseDueAtUtc DATETIME2(7);
    DECLARE @ResolutionDueAtUtc DATETIME2(7);
    DECLARE @Updated INT = 0;

    DECLARE TicketCursor CURSOR LOCAL FAST_FORWARD FOR
        SELECT Id, CreatedAtUtc, FirstResponseMinutes, ResolutionMinutes
        FROM @OpenTickets
        ORDER BY Id;

    OPEN TicketCursor;
    FETCH NEXT FROM TicketCursor INTO @Id, @CreatedAtUtc, @FirstResponseMinutes, @ResolutionMinutes;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        EXEC dbo.sp_BusinessHours_AddMinutes
            @StartUtc = @CreatedAtUtc,
            @Minutes = @FirstResponseMinutes,
            @ResultUtc = @FirstResponseDueAtUtc OUTPUT;

        EXEC dbo.sp_BusinessHours_AddMinutes
            @StartUtc = @CreatedAtUtc,
            @Minutes = @ResolutionMinutes,
            @ResultUtc = @ResolutionDueAtUtc OUTPUT;

        UPDATE dbo.Tickets
        SET FirstResponseDueAtUtc = @FirstResponseDueAtUtc,
            ResolutionDueAtUtc = @ResolutionDueAtUtc,
            UpdatedAtUtc = SYSUTCDATETIME()
        WHERE Id = @Id
          AND (FirstResponseDueAtUtc <> @FirstResponseDueAtUtc OR ResolutionDueAtUtc <> @ResolutionDueAtUtc);

        SET @Updated += @@ROWCOUNT;

        FETCH NEXT FROM TicketCursor INTO @Id, @CreatedAtUtc, @FirstResponseMinutes, @ResolutionMinutes;
    END

    CLOSE TicketCursor;
    DEALLOCATE TicketCursor;

    SELECT @Updated AS Updated;
END
GO

-- Idempotent seed used by 003_SeedData.sql: enabled calendar, Mon-Fri
-- 09:00-17:00 in UTC, Saturday and Sunday closed.
CREATE OR ALTER PROCEDURE dbo.sp_BusinessHours_Seed
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.BusinessHoursSettings WHERE Id = 1)
    BEGIN
        INSERT INTO dbo.BusinessHoursSettings (Id, IsEnabled, TimeZoneId)
        VALUES (1, 1, N'UTC');
    END

    INSERT INTO dbo.BusinessHours (DayOfWeek, IsWorkingDay, StartTime, EndTime)
    SELECT v.DayOfWeek, v.IsWorkingDay, v.StartTime, v.EndTime
    FROM
    (
        VALUES
            (0, 0, CAST(NULL AS TIME(0)), CAST(NULL AS TIME(0))),
            (1, 1, CAST('09:00' AS TIME(0)), CAST('17:00' AS TIME(0))),
            (2, 1, CAST('09:00' AS TIME(0)), CAST('17:00' AS TIME(0))),
            (3, 1, CAST('09:00' AS TIME(0)), CAST('17:00' AS TIME(0))),
            (4, 1, CAST('09:00' AS TIME(0)), CAST('17:00' AS TIME(0))),
            (5, 1, CAST('09:00' AS TIME(0)), CAST('17:00' AS TIME(0))),
            (6, 0, CAST(NULL AS TIME(0)), CAST(NULL AS TIME(0)))
    ) v (DayOfWeek, IsWorkingDay, StartTime, EndTime)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.BusinessHours h WHERE h.DayOfWeek = v.DayOfWeek);
END
GO

GO

-- Ticket audit stored procedures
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




GO

-- Canned response stored procedures
CREATE OR ALTER PROCEDURE dbo.sp_CannedResponse_GetAll
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        r.Id,
        r.Title,
        r.Body,
        r.IsActive,
        r.CreatedById,
        ISNULL(p.FullName, u.Email) AS CreatedByName,
        r.CreatedAtUtc,
        r.UpdatedAtUtc
    FROM dbo.CannedResponses r
    LEFT JOIN dbo.AspNetUsers u ON u.Id = r.CreatedById
    LEFT JOIN dbo.UserProfiles p ON p.UserId = r.CreatedById
    ORDER BY r.IsActive DESC, r.Title, r.Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_CannedResponse_GetActive
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        r.Id,
        r.Title,
        r.Body,
        r.IsActive,
        r.CreatedById,
        ISNULL(p.FullName, u.Email) AS CreatedByName,
        r.CreatedAtUtc,
        r.UpdatedAtUtc
    FROM dbo.CannedResponses r
    LEFT JOIN dbo.AspNetUsers u ON u.Id = r.CreatedById
    LEFT JOIN dbo.UserProfiles p ON p.UserId = r.CreatedById
    WHERE r.IsActive = 1
    ORDER BY r.Title, r.Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_CannedResponse_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        r.Id,
        r.Title,
        r.Body,
        r.IsActive,
        r.CreatedById,
        ISNULL(p.FullName, u.Email) AS CreatedByName,
        r.CreatedAtUtc,
        r.UpdatedAtUtc
    FROM dbo.CannedResponses r
    LEFT JOIN dbo.AspNetUsers u ON u.Id = r.CreatedById
    LEFT JOIN dbo.UserProfiles p ON p.UserId = r.CreatedById
    WHERE r.Id = @Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_CannedResponse_Create
    @Title       NVARCHAR(120),
    @Body        NVARCHAR(MAX),
    @CreatedById NVARCHAR(450) = NULL,
    @Id          INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF LEN(LTRIM(RTRIM(@Title))) = 0
    BEGIN
        RAISERROR(N'Title is required.', 16, 1);
        RETURN;
    END

    IF LEN(LTRIM(RTRIM(@Body))) = 0
    BEGIN
        RAISERROR(N'Body is required.', 16, 1);
        RETURN;
    END

    INSERT INTO dbo.CannedResponses (Title, Body, IsActive, CreatedById)
    VALUES (LTRIM(RTRIM(@Title)), LTRIM(RTRIM(@Body)), 1, @CreatedById);

    SET @Id = CAST(SCOPE_IDENTITY() AS INT);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_CannedResponse_Update
    @Id       INT,
    @Title    NVARCHAR(120),
    @Body     NVARCHAR(MAX),
    @IsActive BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF LEN(LTRIM(RTRIM(@Title))) = 0
    BEGIN
        RAISERROR(N'Title is required.', 16, 1);
        RETURN 0;
    END

    IF LEN(LTRIM(RTRIM(@Body))) = 0
    BEGIN
        RAISERROR(N'Body is required.', 16, 1);
        RETURN 0;
    END

    UPDATE dbo.CannedResponses
    SET Title = LTRIM(RTRIM(@Title)),
        Body = LTRIM(RTRIM(@Body)),
        IsActive = @IsActive,
        UpdatedAtUtc = SYSUTCDATETIME()
    WHERE Id = @Id;

    RETURN @@ROWCOUNT;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_CannedResponse_Deactivate
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.CannedResponses
    SET IsActive = 0,
        UpdatedAtUtc = SYSUTCDATETIME()
    WHERE Id = @Id;

    RETURN @@ROWCOUNT;
END
GO


GO

-- Knowledge base stored procedures
CREATE OR ALTER PROCEDURE dbo.sp_KnowledgeArticle_GetPublished
    @Search     NVARCHAR(200) = NULL,
    @CategoryId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT
        a.Id,
        a.Title,
        a.Summary,
        a.Body,
        a.CategoryId,
        c.Name AS CategoryName,
        a.Status,
        a.AuthorId,
        ISNULL(p.FullName, u.Email) AS AuthorName,
        a.PublishedAtUtc,
        a.CreatedAtUtc,
        a.UpdatedAtUtc
    FROM dbo.KnowledgeArticles a
    LEFT JOIN dbo.Categories c ON c.Id = a.CategoryId
    LEFT JOIN dbo.AspNetUsers u ON u.Id = a.AuthorId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = a.AuthorId
    WHERE a.Status = 2
      AND (@CategoryId IS NULL OR a.CategoryId = @CategoryId)
      AND (
            @Search IS NULL
            OR a.Title LIKE N'%' + @Search + N'%'
            OR ISNULL(a.Summary, N'') LIKE N'%' + @Search + N'%'
            OR a.Body LIKE N'%' + @Search + N'%'
          )
    ORDER BY a.PublishedAtUtc DESC, a.Id DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_KnowledgeArticle_GetManage
    @Search     NVARCHAR(200) = NULL,
    @CategoryId INT = NULL,
    @Status     TINYINT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT
        a.Id,
        a.Title,
        a.Summary,
        a.Body,
        a.CategoryId,
        c.Name AS CategoryName,
        a.Status,
        a.AuthorId,
        ISNULL(p.FullName, u.Email) AS AuthorName,
        a.PublishedAtUtc,
        a.CreatedAtUtc,
        a.UpdatedAtUtc
    FROM dbo.KnowledgeArticles a
    LEFT JOIN dbo.Categories c ON c.Id = a.CategoryId
    LEFT JOIN dbo.AspNetUsers u ON u.Id = a.AuthorId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = a.AuthorId
    WHERE (@CategoryId IS NULL OR a.CategoryId = @CategoryId)
      AND (@Status IS NULL OR a.Status = @Status)
      AND (
            @Search IS NULL
            OR a.Title LIKE N'%' + @Search + N'%'
            OR ISNULL(a.Summary, N'') LIKE N'%' + @Search + N'%'
            OR a.Body LIKE N'%' + @Search + N'%'
          )
    ORDER BY CASE WHEN a.Status = 1 THEN 0 ELSE 1 END, a.UpdatedAtUtc DESC, a.CreatedAtUtc DESC, a.Id DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_KnowledgeArticle_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        a.Id,
        a.Title,
        a.Summary,
        a.Body,
        a.CategoryId,
        c.Name AS CategoryName,
        a.Status,
        a.AuthorId,
        ISNULL(p.FullName, u.Email) AS AuthorName,
        a.PublishedAtUtc,
        a.CreatedAtUtc,
        a.UpdatedAtUtc
    FROM dbo.KnowledgeArticles a
    LEFT JOIN dbo.Categories c ON c.Id = a.CategoryId
    LEFT JOIN dbo.AspNetUsers u ON u.Id = a.AuthorId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = a.AuthorId
    WHERE a.Id = @Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_KnowledgeArticle_Create
    @Title      NVARCHAR(200),
    @Summary    NVARCHAR(500) = NULL,
    @Body       NVARCHAR(MAX),
    @CategoryId INT = NULL,
    @Status     TINYINT,
    @AuthorId   NVARCHAR(450) = NULL,
    @Id         INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF LEN(LTRIM(RTRIM(@Title))) = 0
    BEGIN
        RAISERROR(N'Title is required.', 16, 1);
        RETURN;
    END

    IF LEN(LTRIM(RTRIM(@Body))) = 0
    BEGIN
        RAISERROR(N'Body is required.', 16, 1);
        RETURN;
    END

    IF @Status NOT IN (1, 2)
    BEGIN
        RAISERROR(N'Invalid article status.', 16, 1);
        RETURN;
    END

    IF @CategoryId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE Id = @CategoryId)
    BEGIN
        RAISERROR(N'Selected category was not found.', 16, 1);
        RETURN;
    END

    DECLARE @Now DATETIME2(7) = SYSUTCDATETIME();

    INSERT INTO dbo.KnowledgeArticles (Title, Summary, Body, CategoryId, Status, AuthorId, PublishedAtUtc, CreatedAtUtc)
    VALUES (
        LTRIM(RTRIM(@Title)),
        NULLIF(LTRIM(RTRIM(@Summary)), N''),
        LTRIM(RTRIM(@Body)),
        @CategoryId,
        @Status,
        @AuthorId,
        CASE WHEN @Status = 2 THEN @Now ELSE NULL END,
        @Now
    );

    SET @Id = CAST(SCOPE_IDENTITY() AS INT);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_KnowledgeArticle_Update
    @Id         INT,
    @Title      NVARCHAR(200),
    @Summary    NVARCHAR(500) = NULL,
    @Body       NVARCHAR(MAX),
    @CategoryId INT = NULL,
    @Status     TINYINT
AS
BEGIN
    SET NOCOUNT ON;

    IF LEN(LTRIM(RTRIM(@Title))) = 0
    BEGIN
        RAISERROR(N'Title is required.', 16, 1);
        RETURN 0;
    END

    IF LEN(LTRIM(RTRIM(@Body))) = 0
    BEGIN
        RAISERROR(N'Body is required.', 16, 1);
        RETURN 0;
    END

    IF @Status NOT IN (1, 2)
    BEGIN
        RAISERROR(N'Invalid article status.', 16, 1);
        RETURN 0;
    END

    IF @CategoryId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE Id = @CategoryId)
    BEGIN
        RAISERROR(N'Selected category was not found.', 16, 1);
        RETURN 0;
    END

    DECLARE @Now DATETIME2(7) = SYSUTCDATETIME();

    UPDATE dbo.KnowledgeArticles
    SET Title = LTRIM(RTRIM(@Title)),
        Summary = NULLIF(LTRIM(RTRIM(@Summary)), N''),
        Body = LTRIM(RTRIM(@Body)),
        CategoryId = @CategoryId,
        Status = @Status,
        PublishedAtUtc = CASE
            WHEN @Status = 2 THEN ISNULL(PublishedAtUtc, @Now)
            ELSE NULL
        END,
        UpdatedAtUtc = @Now
    WHERE Id = @Id;

    RETURN @@ROWCOUNT;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_KnowledgeArticle_Delete
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM dbo.KnowledgeArticles WHERE Id = @Id;
    RETURN @@ROWCOUNT;
END
GO


GO

-- Reports stored procedures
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
        END AS ResolutionBreached
    FROM dbo.Tickets t
    INNER JOIN dbo.Categories c ON c.Id = t.CategoryId
    INNER JOIN dbo.AspNetUsers ru ON ru.Id = t.RequesterId
    LEFT JOIN dbo.UserProfiles rp ON rp.UserId = t.RequesterId
    LEFT JOIN dbo.AspNetUsers au ON au.Id = t.AssigneeId
    LEFT JOIN dbo.UserProfiles ap ON ap.UserId = t.AssigneeId
    LEFT JOIN dbo.SlaPolicies p ON p.Id = t.SlaPolicyId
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


GO

-- Assignment/escalation rule stored procedures
CREATE OR ALTER PROCEDURE dbo.sp_AssignmentRule_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        r.Id,
        r.Name,
        r.CategoryId,
        c.Name AS CategoryName,
        r.Priority,
        r.AssigneeId,
        ISNULL(p.FullName, u.Email) AS AssigneeName,
        r.SortOrder,
        r.IsActive,
        r.CreatedAtUtc,
        r.UpdatedAtUtc
    FROM dbo.AssignmentRules r
    INNER JOIN dbo.AspNetUsers u ON u.Id = r.AssigneeId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = r.AssigneeId
    LEFT JOIN dbo.Categories c ON c.Id = r.CategoryId
    ORDER BY r.IsActive DESC, r.SortOrder, r.Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_AssignmentRule_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        r.Id,
        r.Name,
        r.CategoryId,
        c.Name AS CategoryName,
        r.Priority,
        r.AssigneeId,
        ISNULL(p.FullName, u.Email) AS AssigneeName,
        r.SortOrder,
        r.IsActive,
        r.CreatedAtUtc,
        r.UpdatedAtUtc
    FROM dbo.AssignmentRules r
    INNER JOIN dbo.AspNetUsers u ON u.Id = r.AssigneeId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = r.AssigneeId
    LEFT JOIN dbo.Categories c ON c.Id = r.CategoryId
    WHERE r.Id = @Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_AssignmentRule_Create
    @Name       NVARCHAR(120),
    @CategoryId INT = NULL,
    @Priority   TINYINT = NULL,
    @AssigneeId NVARCHAR(450),
    @SortOrder  INT = 100,
    @IsActive   BIT = 1,
    @Id         INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF LEN(LTRIM(RTRIM(@Name))) = 0
    BEGIN
        RAISERROR(N'Rule name is required.', 16, 1);
        RETURN;
    END
    IF @AssigneeId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.AspNetUsers WHERE Id = @AssigneeId)
    BEGIN
        RAISERROR(N'Assignee was not found.', 16, 1);
        RETURN;
    END
    IF @CategoryId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE Id = @CategoryId)
    BEGIN
        RAISERROR(N'Category was not found.', 16, 1);
        RETURN;
    END
    IF @Priority IS NOT NULL AND @Priority NOT BETWEEN 1 AND 4
    BEGIN
        RAISERROR(N'Priority is invalid.', 16, 1);
        RETURN;
    END

    INSERT INTO dbo.AssignmentRules (Name, CategoryId, Priority, AssigneeId, SortOrder, IsActive)
    VALUES (LTRIM(RTRIM(@Name)), @CategoryId, @Priority, @AssigneeId, @SortOrder, @IsActive);
    SET @Id = CAST(SCOPE_IDENTITY() AS INT);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_AssignmentRule_Update
    @Id         INT,
    @Name       NVARCHAR(120),
    @CategoryId INT = NULL,
    @Priority   TINYINT = NULL,
    @AssigneeId NVARCHAR(450),
    @SortOrder  INT = 100,
    @IsActive   BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    IF LEN(LTRIM(RTRIM(@Name))) = 0
    BEGIN
        RAISERROR(N'Rule name is required.', 16, 1);
        RETURN 0;
    END
    IF @AssigneeId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.AspNetUsers WHERE Id = @AssigneeId)
    BEGIN
        RAISERROR(N'Assignee was not found.', 16, 1);
        RETURN 0;
    END
    IF @CategoryId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE Id = @CategoryId)
    BEGIN
        RAISERROR(N'Category was not found.', 16, 1);
        RETURN 0;
    END
    IF @Priority IS NOT NULL AND @Priority NOT BETWEEN 1 AND 4
    BEGIN
        RAISERROR(N'Priority is invalid.', 16, 1);
        RETURN 0;
    END

    UPDATE dbo.AssignmentRules
    SET Name = LTRIM(RTRIM(@Name)),
        CategoryId = @CategoryId,
        Priority = @Priority,
        AssigneeId = @AssigneeId,
        SortOrder = @SortOrder,
        IsActive = @IsActive,
        UpdatedAtUtc = SYSUTCDATETIME()
    WHERE Id = @Id;

    RETURN @@ROWCOUNT;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_AssignmentRule_Deactivate
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.AssignmentRules SET IsActive = 0, UpdatedAtUtc = SYSUTCDATETIME() WHERE Id = @Id;
    RETURN @@ROWCOUNT;
END
GO

-- Returns best matching assignee for a ticket context. NULL means no match.
CREATE OR ALTER PROCEDURE dbo.sp_AssignmentRule_FindMatch
    @CategoryId INT = NULL,
    @Priority   TINYINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP (1) r.AssigneeId
    FROM dbo.AssignmentRules r
    INNER JOIN dbo.AspNetUsers u ON u.Id = r.AssigneeId
    WHERE r.IsActive = 1
      AND (r.CategoryId IS NULL OR r.CategoryId = @CategoryId)
      AND (r.Priority IS NULL OR r.Priority = @Priority)
    ORDER BY
        CASE WHEN r.CategoryId = @CategoryId AND r.Priority = @Priority THEN 0
             WHEN r.CategoryId = @CategoryId AND r.Priority IS NULL THEN 1
             WHEN r.CategoryId IS NULL AND r.Priority = @Priority THEN 2
             ELSE 3 END,
        r.SortOrder,
        r.Id;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_EscalationRule_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        r.Id,
        r.Name,
        r.TriggerType,
        r.SlaTarget,
        r.CategoryId,
        c.Name AS CategoryName,
        r.Priority,
        r.AssignToUserId,
        ISNULL(p.FullName, u.Email) AS AssignToName,
        r.SetPriority,
        r.IsActive,
        r.CreatedAtUtc,
        r.UpdatedAtUtc
    FROM dbo.EscalationRules r
    LEFT JOIN dbo.Categories c ON c.Id = r.CategoryId
    LEFT JOIN dbo.AspNetUsers u ON u.Id = r.AssignToUserId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = r.AssignToUserId
    ORDER BY r.IsActive DESC, r.TriggerType, r.SlaTarget, r.Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_EscalationRule_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        r.Id,
        r.Name,
        r.TriggerType,
        r.SlaTarget,
        r.CategoryId,
        c.Name AS CategoryName,
        r.Priority,
        r.AssignToUserId,
        ISNULL(p.FullName, u.Email) AS AssignToName,
        r.SetPriority,
        r.IsActive,
        r.CreatedAtUtc,
        r.UpdatedAtUtc
    FROM dbo.EscalationRules r
    LEFT JOIN dbo.Categories c ON c.Id = r.CategoryId
    LEFT JOIN dbo.AspNetUsers u ON u.Id = r.AssignToUserId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = r.AssignToUserId
    WHERE r.Id = @Id;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_EscalationRule_Create
    @Name           NVARCHAR(120),
    @TriggerType    TINYINT,
    @SlaTarget      TINYINT,
    @CategoryId     INT = NULL,
    @Priority       TINYINT = NULL,
    @AssignToUserId NVARCHAR(450) = NULL,
    @SetPriority    TINYINT = NULL,
    @IsActive       BIT = 1,
    @Id             INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF LEN(LTRIM(RTRIM(@Name))) = 0 BEGIN RAISERROR(N'Rule name is required.', 16, 1); RETURN; END
    IF @TriggerType NOT IN (1, 2) BEGIN RAISERROR(N'Invalid trigger type.', 16, 1); RETURN; END
    IF @SlaTarget NOT IN (1, 2, 3) BEGIN RAISERROR(N'Invalid SLA target.', 16, 1); RETURN; END
    IF @AssignToUserId IS NULL AND @SetPriority IS NULL BEGIN RAISERROR(N'Select at least one escalation action.', 16, 1); RETURN; END
    IF @CategoryId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE Id = @CategoryId) BEGIN RAISERROR(N'Category was not found.', 16, 1); RETURN; END
    IF @AssignToUserId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.AspNetUsers WHERE Id = @AssignToUserId) BEGIN RAISERROR(N'Assign-to user was not found.', 16, 1); RETURN; END
    IF @Priority IS NOT NULL AND @Priority NOT BETWEEN 1 AND 4 BEGIN RAISERROR(N'Priority is invalid.', 16, 1); RETURN; END
    IF @SetPriority IS NOT NULL AND @SetPriority NOT BETWEEN 1 AND 4 BEGIN RAISERROR(N'Set priority is invalid.', 16, 1); RETURN; END

    INSERT INTO dbo.EscalationRules (Name, TriggerType, SlaTarget, CategoryId, Priority, AssignToUserId, SetPriority, IsActive)
    VALUES (LTRIM(RTRIM(@Name)), @TriggerType, @SlaTarget, @CategoryId, @Priority, @AssignToUserId, @SetPriority, @IsActive);
    SET @Id = CAST(SCOPE_IDENTITY() AS INT);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_EscalationRule_Update
    @Id             INT,
    @Name           NVARCHAR(120),
    @TriggerType    TINYINT,
    @SlaTarget      TINYINT,
    @CategoryId     INT = NULL,
    @Priority       TINYINT = NULL,
    @AssignToUserId NVARCHAR(450) = NULL,
    @SetPriority    TINYINT = NULL,
    @IsActive       BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    IF LEN(LTRIM(RTRIM(@Name))) = 0 BEGIN RAISERROR(N'Rule name is required.', 16, 1); RETURN 0; END
    IF @TriggerType NOT IN (1, 2) BEGIN RAISERROR(N'Invalid trigger type.', 16, 1); RETURN 0; END
    IF @SlaTarget NOT IN (1, 2, 3) BEGIN RAISERROR(N'Invalid SLA target.', 16, 1); RETURN 0; END
    IF @AssignToUserId IS NULL AND @SetPriority IS NULL BEGIN RAISERROR(N'Select at least one escalation action.', 16, 1); RETURN 0; END
    IF @CategoryId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE Id = @CategoryId) BEGIN RAISERROR(N'Category was not found.', 16, 1); RETURN 0; END
    IF @AssignToUserId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.AspNetUsers WHERE Id = @AssignToUserId) BEGIN RAISERROR(N'Assign-to user was not found.', 16, 1); RETURN 0; END
    IF @Priority IS NOT NULL AND @Priority NOT BETWEEN 1 AND 4 BEGIN RAISERROR(N'Priority is invalid.', 16, 1); RETURN 0; END
    IF @SetPriority IS NOT NULL AND @SetPriority NOT BETWEEN 1 AND 4 BEGIN RAISERROR(N'Set priority is invalid.', 16, 1); RETURN 0; END

    UPDATE dbo.EscalationRules
    SET Name = LTRIM(RTRIM(@Name)),
        TriggerType = @TriggerType,
        SlaTarget = @SlaTarget,
        CategoryId = @CategoryId,
        Priority = @Priority,
        AssignToUserId = @AssignToUserId,
        SetPriority = @SetPriority,
        IsActive = @IsActive,
        UpdatedAtUtc = SYSUTCDATETIME()
    WHERE Id = @Id;

    RETURN @@ROWCOUNT;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_EscalationRule_Deactivate
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.EscalationRules SET IsActive = 0, UpdatedAtUtc = SYSUTCDATETIME() WHERE Id = @Id;
    RETURN @@ROWCOUNT;
END
GO
-- Escalation run: applies active escalation rules to open at-risk/breached tickets.
-- Dedupe prevents the same rule firing repeatedly for same ticket/trigger/target.
CREATE OR ALTER PROCEDURE dbo.sp_Escalation_Run
    @AtRiskMinutes INT = 60
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Now DATETIME2(7) = SYSUTCDATETIME();
    DECLARE @AtRiskUntil DATETIME2(7) = DATEADD(MINUTE, @AtRiskMinutes, @Now);
    DECLARE @Applied INT = 0;

    DECLARE @TicketId INT, @RuleId INT, @TriggerType TINYINT, @SlaTarget TINYINT, @AssignToUserId NVARCHAR(450), @SetPriority TINYINT, @RuleName NVARCHAR(120);
    DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
        SELECT t.Id, r.Id, r.TriggerType, r.SlaTarget, r.AssignToUserId, r.SetPriority, r.Name
        FROM dbo.Tickets t
        INNER JOIN dbo.EscalationRules r ON r.IsActive = 1
        WHERE t.ResolvedAtUtc IS NULL
          AND t.Status <> 6
          AND (r.CategoryId IS NULL OR r.CategoryId = t.CategoryId)
          AND (r.Priority IS NULL OR r.Priority = t.Priority)
          AND (
                (r.TriggerType = 2 AND r.SlaTarget = 1 AND t.FirstRespondedAtUtc IS NULL AND t.FirstResponseDueAtUtc < @Now)
             OR (r.TriggerType = 2 AND r.SlaTarget = 2 AND t.ResolutionDueAtUtc < @Now)
             OR (r.TriggerType = 2 AND r.SlaTarget = 3 AND ((t.FirstRespondedAtUtc IS NULL AND t.FirstResponseDueAtUtc < @Now) OR t.ResolutionDueAtUtc < @Now))
             OR (r.TriggerType = 1 AND r.SlaTarget = 1 AND t.FirstRespondedAtUtc IS NULL AND t.FirstResponseDueAtUtc >= @Now AND t.FirstResponseDueAtUtc <= @AtRiskUntil)
             OR (r.TriggerType = 1 AND r.SlaTarget = 2 AND t.ResolutionDueAtUtc >= @Now AND t.ResolutionDueAtUtc <= @AtRiskUntil)
             OR (r.TriggerType = 1 AND r.SlaTarget = 3 AND ((t.FirstRespondedAtUtc IS NULL AND t.FirstResponseDueAtUtc >= @Now AND t.FirstResponseDueAtUtc <= @AtRiskUntil) OR (t.ResolutionDueAtUtc >= @Now AND t.ResolutionDueAtUtc <= @AtRiskUntil)))
          )
          AND NOT EXISTS (
                SELECT 1 FROM dbo.TicketEscalationLogs l
                WHERE l.TicketId = t.Id AND l.RuleId = r.Id AND l.TriggerType = r.TriggerType AND l.SlaTarget = r.SlaTarget
          )
        ORDER BY t.Id, r.Id;

    OPEN cur;
    FETCH NEXT FROM cur INTO @TicketId, @RuleId, @TriggerType, @SlaTarget, @AssignToUserId, @SetPriority, @RuleName;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        DECLARE @OldPriority TINYINT, @OldAssignee NVARCHAR(450), @TicketNumber NVARCHAR(20), @OldStatus TINYINT;
        SELECT @OldPriority = Priority, @OldAssignee = AssigneeId, @TicketNumber = TicketNumber, @OldStatus = Status
        FROM dbo.Tickets WHERE Id = @TicketId;

        IF @TicketNumber IS NOT NULL AND @OldStatus <> 6
        BEGIN
            DECLARE @DidChange BIT = 0;
            DECLARE @ActionSummary NVARCHAR(400) = N'Escalation rule "' + @RuleName + N'" applied.';
            DECLARE @Details NVARCHAR(1000) = N'Rule: ' + @RuleName;

            IF @SetPriority IS NOT NULL AND @SetPriority <> @OldPriority AND @SetPriority BETWEEN 1 AND 4
            BEGIN
                UPDATE dbo.Tickets SET Priority = @SetPriority, UpdatedAtUtc = SYSUTCDATETIME() WHERE Id = @TicketId AND Priority <> @SetPriority;
                IF @@ROWCOUNT > 0
                BEGIN
                    SET @DidChange = 1;
                    SET @Details = @Details + N'; priority escalated';
                    SET @ActionSummary = N'Priority escalated by rule "' + @RuleName + N'".';
                END
            END

            IF @AssignToUserId IS NOT NULL AND ISNULL(@OldAssignee, N'') <> @AssignToUserId
               AND EXISTS (SELECT 1 FROM dbo.AspNetUsers WHERE Id = @AssignToUserId)
            BEGIN
                DECLARE @AssignResult INT = 0;
                EXEC @AssignResult = dbo.sp_Ticket_Assign @Id = @TicketId, @AssigneeId = @AssignToUserId, @ActorId = NULL;
                IF @AssignResult > 0
                BEGIN
                    SET @DidChange = 1;
                    SET @Details = @Details + N'; assigned by escalation rule';
                    SET @ActionSummary = N'Escalated by rule "' + @RuleName + N'".';
                END
            END

            IF @DidChange = 1
            BEGIN
                INSERT INTO dbo.TicketEscalationLogs (TicketId, RuleId, TriggerType, SlaTarget, ActionSummary)
                VALUES (@TicketId, @RuleId, @TriggerType, @SlaTarget, @ActionSummary);
                SET @Applied = @Applied + 1;

                DECLARE @Title NVARCHAR(200) = N'Ticket escalated: ' + @TicketNumber;
                DECLARE @NotifType TINYINT = CASE WHEN @TriggerType = 2 THEN 6 ELSE 5 END;
                DECLARE @NotifTarget TINYINT = CASE WHEN @SlaTarget = 1 THEN 1 ELSE 2 END;
                DECLARE @Dedupe NVARCHAR(200) = N'escalation:' + CAST(@RuleId AS NVARCHAR(20)) + N':' + CAST(@TicketId AS NVARCHAR(20)) + N':' + CAST(@TriggerType AS NVARCHAR(5)) + N':' + CAST(@SlaTarget AS NVARCHAR(5));
                INSERT INTO dbo.Notifications (UserId, TicketId, Type, Title, Message, Target, DedupeKey)
                SELECT u.Id, @TicketId, @NotifType, @Title, @ActionSummary, @NotifTarget, @Dedupe
                FROM dbo.AspNetUsers u
                INNER JOIN dbo.AspNetUserRoles ur ON ur.UserId = u.Id
                INNER JOIN dbo.AspNetRoles r ON r.Id = ur.RoleId
                WHERE r.Name IN (N'Administrator', N'Agent')
                  AND NOT EXISTS (SELECT 1 FROM dbo.Notifications n WHERE n.DedupeKey = @Dedupe AND n.UserId = u.Id)
                GROUP BY u.Id;
            END
            ELSE
            BEGIN
                -- Mark seen to avoid repeated no-op attempts.
                IF NOT EXISTS (SELECT 1 FROM dbo.TicketEscalationLogs l WHERE l.TicketId = @TicketId AND l.RuleId = @RuleId AND l.TriggerType = @TriggerType AND l.SlaTarget = @SlaTarget)
                    INSERT INTO dbo.TicketEscalationLogs (TicketId, RuleId, TriggerType, SlaTarget, ActionSummary)
                    VALUES (@TicketId, @RuleId, @TriggerType, @SlaTarget, N'Rule matched but no changes were needed.');
            END
        END

        FETCH NEXT FROM cur INTO @TicketId, @RuleId, @TriggerType, @SlaTarget, @AssignToUserId, @SetPriority, @RuleName;
    END
    CLOSE cur;
    DEALLOCATE cur;

    SELECT @Applied AS AppliedCount;
END
GO


GO

-- Ticket satisfaction (CSAT) stored procedures
CREATE OR ALTER PROCEDURE dbo.sp_TicketSatisfaction_GetByTicket
    @TicketId INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP (1)
        s.Id,
        s.TicketId,
        s.RequesterId,
        COALESCE(NULLIF(LTRIM(RTRIM(p.FullName)), N''), u.Email, u.UserName) AS RequesterName,
        s.Rating,
        s.Comment,
        s.CreatedAtUtc
    FROM dbo.TicketSatisfactions s
    LEFT JOIN dbo.AspNetUsers u ON u.Id = s.RequesterId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = u.Id
    WHERE s.TicketId = @TicketId;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_TicketSatisfaction_Create
    @TicketId    INT,
    @RequesterId NVARCHAR(450),
    @Rating      TINYINT,
    @Comment     NVARCHAR(1000) = NULL,
    @Id          INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Tickets WHERE Id = @TicketId)
    BEGIN
        RAISERROR(N'Ticket not found.', 16, 1);
        RETURN;
    END

    IF @Rating < 1 OR @Rating > 5
    BEGIN
        RAISERROR(N'Rating must be between 1 and 5.', 16, 1);
        RETURN;
    END

    DECLARE @TicketRequesterId NVARCHAR(450);
    DECLARE @Status TINYINT;
    SELECT @TicketRequesterId = RequesterId, @Status = Status FROM dbo.Tickets WHERE Id = @TicketId;

    IF @TicketRequesterId <> @RequesterId
    BEGIN
        RAISERROR(N'Only the ticket requester can submit feedback for this ticket.', 16, 1);
        RETURN;
    END

    IF @Status NOT IN (5, 6) -- Resolved, Closed
    BEGIN
        RAISERROR(N'Feedback can only be submitted after the ticket is resolved or closed.', 16, 1);
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.TicketSatisfactions WHERE TicketId = @TicketId)
    BEGIN
        RAISERROR(N'Feedback has already been submitted for this ticket.', 16, 1);
        RETURN;
    END

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO dbo.TicketSatisfactions (TicketId, RequesterId, Rating, Comment)
        VALUES (@TicketId, @RequesterId, @Rating, NULLIF(LTRIM(RTRIM(@Comment)), N''));

        SET @Id = CAST(SCOPE_IDENTITY() AS INT);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO


GO

-- Ticket linking stored procedures
CREATE OR ALTER PROCEDURE dbo.sp_TicketLink_GetByTicket
    @TicketId INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        l.Id,
        l.SourceTicketId,
        l.TargetTicketId,
        l.LinkType,
        l.CreatedById,
        COALESCE(NULLIF(LTRIM(RTRIM(p.FullName)), N''), u.Email, u.UserName) AS CreatedByName,
        l.CreatedAtUtc,
        -- Related ticket details (whether source or target perspective)
        CASE WHEN l.SourceTicketId = @TicketId THEN t.Id ELSE s.Id END AS LinkedTicketId,
        CASE WHEN l.SourceTicketId = @TicketId THEN t.TicketNumber ELSE s.TicketNumber END AS LinkedTicketNumber,
        CASE WHEN l.SourceTicketId = @TicketId THEN t.Subject ELSE s.Subject END AS LinkedSubject,
        CASE WHEN l.SourceTicketId = @TicketId THEN t.Status ELSE s.Status END AS LinkedStatus,
        CASE WHEN l.SourceTicketId = @TicketId THEN t.Priority ELSE s.Priority END AS LinkedPriority
    FROM dbo.TicketLinks l
    INNER JOIN dbo.Tickets s ON s.Id = l.SourceTicketId
    INNER JOIN dbo.Tickets t ON t.Id = l.TargetTicketId
    LEFT JOIN dbo.AspNetUsers u ON u.Id = l.CreatedById
    LEFT JOIN dbo.UserProfiles p ON p.UserId = u.Id
    WHERE l.SourceTicketId = @TicketId OR l.TargetTicketId = @TicketId
    ORDER BY l.CreatedAtUtc DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_TicketLink_Create
    @SourceTicketId INT,
    @TargetTicketId INT,
    @LinkType       TINYINT = 1,
    @CreatedById    NVARCHAR(450) = NULL,
    @Id             INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @SourceTicketId = @TargetTicketId
    BEGIN
        RAISERROR(N'A ticket cannot be linked to itself.', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Tickets WHERE Id = @SourceTicketId) OR NOT EXISTS (SELECT 1 FROM dbo.Tickets WHERE Id = @TargetTicketId)
    BEGIN
        RAISERROR(N'One or both tickets do not exist.', 16, 1);
        RETURN;
    END

    IF @LinkType NOT IN (1, 2)
    BEGIN
        RAISERROR(N'Invalid link type.', 16, 1);
        RETURN;
    END

    -- Check if link already exists in either direction for this type
    IF EXISTS (
        SELECT 1 FROM dbo.TicketLinks 
        WHERE LinkType = @LinkType 
          AND ((SourceTicketId = @SourceTicketId AND TargetTicketId = @TargetTicketId)
            OR (SourceTicketId = @TargetTicketId AND TargetTicketId = @SourceTicketId))
    )
    BEGIN
        RAISERROR(N'These tickets are already linked with this link type.', 16, 1);
        RETURN;
    END

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO dbo.TicketLinks (SourceTicketId, TargetTicketId, LinkType, CreatedById)
        VALUES (@SourceTicketId, @TargetTicketId, @LinkType, @CreatedById);

        SET @Id = CAST(SCOPE_IDENTITY() AS INT);

        -- Audit logs on both source and target
        DECLARE @SourceNum NVARCHAR(50) = (SELECT TicketNumber FROM dbo.Tickets WHERE Id = @SourceTicketId);
        DECLARE @TargetNum NVARCHAR(50) = (SELECT TicketNumber FROM dbo.Tickets WHERE Id = @TargetTicketId);
        DECLARE @TypeName NVARCHAR(50) = CASE WHEN @LinkType = 2 THEN N'Duplicate of' else N'Related to' END;

        INSERT INTO dbo.TicketAuditLogs (TicketId, ActorId, EventType, Title, Details)
        VALUES (@SourceTicketId, @CreatedById, 1, N'Ticket linked', @TypeName + N' ' + @TargetNum);

        INSERT INTO dbo.TicketAuditLogs (TicketId, ActorId, EventType, Title, Details)
        VALUES (@TargetTicketId, @CreatedById, 1, N'Ticket linked', @TypeName + N' ' + @SourceNum);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_TicketLink_Delete
    @Id          INT,
    @ActorId     NVARCHAR(450) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @SourceId INT, @TargetId INT;
    SELECT @SourceId = SourceTicketId, @TargetId = TargetTicketId FROM dbo.TicketLinks WHERE Id = @Id;

    IF @SourceId IS NULL
    BEGIN
        RETURN 0;
    END

    BEGIN TRY
        BEGIN TRANSACTION;

        DELETE FROM dbo.TicketLinks WHERE Id = @Id;

        INSERT INTO dbo.TicketAuditLogs (TicketId, ActorId, EventType, Title, Details)
        VALUES (@SourceId, @ActorId, 1, N'Ticket link removed', N'Unlinked from ticket ID ' + CAST(@TargetId AS NVARCHAR(20)));

        INSERT INTO dbo.TicketAuditLogs (TicketId, ActorId, EventType, Title, Details)
        VALUES (@TargetId, @ActorId, 1, N'Ticket link removed', N'Unlinked from ticket ID ' + CAST(@SourceId AS NVARCHAR(20)));

        COMMIT TRANSACTION;
        RETURN 1;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO

