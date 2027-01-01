USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO

IF OBJECT_ID(N'dbo.AssignmentRules', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.AssignmentRules
    (
        Id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_AssignmentRules PRIMARY KEY,
        Name         NVARCHAR(120)     NOT NULL,
        CategoryId   INT               NULL,
        Priority     TINYINT           NULL,
        AssigneeId   NVARCHAR(450)     NOT NULL,
        SortOrder    INT               NOT NULL CONSTRAINT DF_AssignmentRules_SortOrder DEFAULT (100),
        IsActive     BIT               NOT NULL CONSTRAINT DF_AssignmentRules_IsActive DEFAULT (1),
        CreatedAtUtc DATETIME2(7)      NOT NULL CONSTRAINT DF_AssignmentRules_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        UpdatedAtUtc DATETIME2(7)      NULL,
        CONSTRAINT FK_AssignmentRules_Category FOREIGN KEY (CategoryId) REFERENCES dbo.Categories (Id),
        CONSTRAINT FK_AssignmentRules_Assignee FOREIGN KEY (AssigneeId) REFERENCES dbo.AspNetUsers (Id),
        CONSTRAINT CK_AssignmentRules_Name CHECK (LEN(LTRIM(RTRIM(Name))) > 0),
        CONSTRAINT CK_AssignmentRules_Priority CHECK (Priority IS NULL OR Priority BETWEEN 1 AND 4),
        CONSTRAINT CK_AssignmentRules_SortOrder CHECK (SortOrder >= 0)
    );

    CREATE INDEX IX_AssignmentRules_Active_Order ON dbo.AssignmentRules (IsActive, SortOrder, Id);
    CREATE INDEX IX_AssignmentRules_Category_Priority ON dbo.AssignmentRules (CategoryId, Priority);
END
GO

IF OBJECT_ID(N'dbo.EscalationRules', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.EscalationRules
    (
        Id             INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_EscalationRules PRIMARY KEY,
        Name           NVARCHAR(120)     NOT NULL,
        TriggerType    TINYINT           NOT NULL, -- 1=AtRisk, 2=Breached
        SlaTarget      TINYINT           NOT NULL, -- 1=FirstResponse, 2=Resolution, 3=Any
        CategoryId     INT               NULL,
        Priority       TINYINT           NULL,
        AssignToUserId NVARCHAR(450)     NULL,
        SetPriority    TINYINT           NULL,
        IsActive       BIT               NOT NULL CONSTRAINT DF_EscalationRules_IsActive DEFAULT (1),
        CreatedAtUtc   DATETIME2(7)      NOT NULL CONSTRAINT DF_EscalationRules_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        UpdatedAtUtc   DATETIME2(7)      NULL,
        CONSTRAINT FK_EscalationRules_Category FOREIGN KEY (CategoryId) REFERENCES dbo.Categories (Id),
        CONSTRAINT FK_EscalationRules_AssignTo FOREIGN KEY (AssignToUserId) REFERENCES dbo.AspNetUsers (Id),
        CONSTRAINT CK_EscalationRules_Name CHECK (LEN(LTRIM(RTRIM(Name))) > 0),
        CONSTRAINT CK_EscalationRules_Trigger CHECK (TriggerType IN (1, 2)),
        CONSTRAINT CK_EscalationRules_Target CHECK (SlaTarget IN (1, 2, 3)),
        CONSTRAINT CK_EscalationRules_Priority CHECK (Priority IS NULL OR Priority BETWEEN 1 AND 4),
        CONSTRAINT CK_EscalationRules_SetPriority CHECK (SetPriority IS NULL OR SetPriority BETWEEN 1 AND 4),
        CONSTRAINT CK_EscalationRules_Action CHECK (AssignToUserId IS NOT NULL OR SetPriority IS NOT NULL)
    );

    CREATE INDEX IX_EscalationRules_Active ON dbo.EscalationRules (IsActive, TriggerType, SlaTarget);
END
GO

IF OBJECT_ID(N'dbo.TicketEscalationLogs', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TicketEscalationLogs
    (
        Id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_TicketEscalationLogs PRIMARY KEY,
        TicketId     INT                NOT NULL,
        RuleId       INT                NOT NULL,
        TriggerType  TINYINT            NOT NULL,
        SlaTarget    TINYINT            NOT NULL,
        ActionSummary NVARCHAR(400)     NOT NULL,
        CreatedAtUtc DATETIME2(7)       NOT NULL CONSTRAINT DF_TicketEscalationLogs_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT FK_TicketEscalationLogs_Ticket FOREIGN KEY (TicketId) REFERENCES dbo.Tickets (Id) ON DELETE CASCADE,
        CONSTRAINT FK_TicketEscalationLogs_Rule FOREIGN KEY (RuleId) REFERENCES dbo.EscalationRules (Id) ON DELETE CASCADE
    );

    CREATE UNIQUE INDEX UX_TicketEscalationLogs_Dedupe ON dbo.TicketEscalationLogs (TicketId, RuleId, TriggerType, SlaTarget);
    CREATE INDEX IX_TicketEscalationLogs_TicketId ON dbo.TicketEscalationLogs (TicketId, CreatedAtUtc DESC);
END
GO
-- Assignment & escalation rule stored procedures and ticket-create hook.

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
