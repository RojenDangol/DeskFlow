USE [DeskFlowDb];
GO

-- Required by SQL Server filtered indexes (e.g. UX_SlaPolicies_Priority_Active).
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO

IF OBJECT_ID(N'dbo.Categories', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Categories
    (
        Id          INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Categories PRIMARY KEY,
        Name        NVARCHAR(100)     NOT NULL,
        Description NVARCHAR(500)     NULL,
        IsActive    BIT               NOT NULL CONSTRAINT DF_Categories_IsActive DEFAULT (1),
        CreatedAtUtc DATETIME2(7)     NOT NULL CONSTRAINT DF_Categories_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        UpdatedAtUtc DATETIME2(7)     NULL
    );

    CREATE UNIQUE INDEX UX_Categories_Name ON dbo.Categories (Name);
END
GO

IF OBJECT_ID(N'dbo.UserProfiles', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.UserProfiles
    (
        UserId       NVARCHAR(450)  NOT NULL CONSTRAINT PK_UserProfiles PRIMARY KEY,
        FullName     NVARCHAR(200)  NOT NULL,
        Department   NVARCHAR(100)  NULL,
        JobTitle     NVARCHAR(100)  NULL,
        IsActive     BIT            NOT NULL CONSTRAINT DF_UserProfiles_IsActive DEFAULT (1),
        CreatedAtUtc DATETIME2(7)   NOT NULL CONSTRAINT DF_UserProfiles_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        UpdatedAtUtc DATETIME2(7)   NULL,
        CONSTRAINT FK_UserProfiles_AspNetUsers FOREIGN KEY (UserId) REFERENCES dbo.AspNetUsers (Id) ON DELETE CASCADE
    );
END
GO

IF OBJECT_ID(N'dbo.SlaPolicies', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.SlaPolicies
    (
        Id                   INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_SlaPolicies PRIMARY KEY,
        Name                 NVARCHAR(100)     NOT NULL,
        Priority             TINYINT           NOT NULL,
        FirstResponseMinutes INT                NOT NULL,
        ResolutionMinutes    INT                NOT NULL,
        IsActive             BIT                NOT NULL CONSTRAINT DF_SlaPolicies_IsActive DEFAULT (1),
        CreatedAtUtc         DATETIME2(7)       NOT NULL CONSTRAINT DF_SlaPolicies_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        UpdatedAtUtc         DATETIME2(7)       NULL,
        CONSTRAINT CK_SlaPolicies_Priority CHECK (Priority BETWEEN 1 AND 4),
        CONSTRAINT CK_SlaPolicies_FirstResponseMinutes CHECK (FirstResponseMinutes > 0),
        CONSTRAINT CK_SlaPolicies_ResolutionMinutes CHECK (ResolutionMinutes > 0)
    );

    CREATE UNIQUE INDEX UX_SlaPolicies_Name ON dbo.SlaPolicies (Name);
    CREATE UNIQUE INDEX UX_SlaPolicies_Priority_Active ON dbo.SlaPolicies (Priority) WHERE IsActive = 1;
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.sequences WHERE name = N'TicketNumberSequence' AND schema_id = SCHEMA_ID(N'dbo'))
BEGIN
    CREATE SEQUENCE dbo.TicketNumberSequence AS INT START WITH 1 INCREMENT BY 1;
END
GO

IF OBJECT_ID(N'dbo.Tickets', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Tickets
    (
        Id                    INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Tickets PRIMARY KEY,
        TicketNumber          NVARCHAR(20)      NOT NULL CONSTRAINT UQ_Tickets_TicketNumber UNIQUE,
        Subject               NVARCHAR(200)     NOT NULL,
        Description           NVARCHAR(MAX)     NOT NULL,
        Status                TINYINT           NOT NULL CONSTRAINT DF_Tickets_Status DEFAULT (1),
        Priority              TINYINT           NOT NULL,
        CategoryId            INT               NULL,
        RequesterId           NVARCHAR(450)     NOT NULL,
        AssigneeId            NVARCHAR(450)     NULL,
        SlaPolicyId           INT               NULL,
        FirstResponseDueAtUtc DATETIME2(7)      NOT NULL,
        FirstRespondedAtUtc   DATETIME2(7)      NULL,
        ResolutionDueAtUtc    DATETIME2(7)      NOT NULL,
        ResolvedAtUtc         DATETIME2(7)      NULL,
        ClosedAtUtc           DATETIME2(7)      NULL,
        CreatedAtUtc          DATETIME2(7)      NOT NULL CONSTRAINT DF_Tickets_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        UpdatedAtUtc          DATETIME2(7)      NULL,
        CONSTRAINT CK_Tickets_Status CHECK (Status BETWEEN 1 AND 6),
        CONSTRAINT CK_Tickets_Priority CHECK (Priority BETWEEN 1 AND 4),
        CONSTRAINT FK_Tickets_Categories FOREIGN KEY (CategoryId) REFERENCES dbo.Categories (Id),
        CONSTRAINT FK_Tickets_Requester FOREIGN KEY (RequesterId) REFERENCES dbo.AspNetUsers (Id),
        CONSTRAINT FK_Tickets_Assignee FOREIGN KEY (AssigneeId) REFERENCES dbo.AspNetUsers (Id),
        CONSTRAINT FK_Tickets_SlaPolicy FOREIGN KEY (SlaPolicyId) REFERENCES dbo.SlaPolicies (Id)
    );

    CREATE INDEX IX_Tickets_Status ON dbo.Tickets (Status);
    CREATE INDEX IX_Tickets_RequesterId ON dbo.Tickets (RequesterId);
    CREATE INDEX IX_Tickets_AssigneeId ON dbo.Tickets (AssigneeId);
    CREATE INDEX IX_Tickets_CategoryId ON dbo.Tickets (CategoryId);
    CREATE INDEX IX_Tickets_CreatedAtUtc ON dbo.Tickets (CreatedAtUtc);
END
GO

IF OBJECT_ID(N'dbo.TicketComments', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TicketComments
    (
        Id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_TicketComments PRIMARY KEY,
        TicketId     INT                NOT NULL,
        AuthorId     NVARCHAR(450)      NOT NULL,
        Body         NVARCHAR(MAX)      NOT NULL,
        IsInternal   BIT                NOT NULL CONSTRAINT DF_TicketComments_IsInternal DEFAULT (0),
        CreatedAtUtc DATETIME2(7)       NOT NULL CONSTRAINT DF_TicketComments_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        UpdatedAtUtc DATETIME2(7)       NULL,
        CONSTRAINT FK_TicketComments_Tickets FOREIGN KEY (TicketId) REFERENCES dbo.Tickets (Id) ON DELETE CASCADE,
        CONSTRAINT FK_TicketComments_Author FOREIGN KEY (AuthorId) REFERENCES dbo.AspNetUsers (Id),
        CONSTRAINT CK_TicketComments_Body CHECK (LEN(LTRIM(RTRIM(Body))) > 0)
    );

    CREATE INDEX IX_TicketComments_TicketId_CreatedAtUtc ON dbo.TicketComments (TicketId, CreatedAtUtc);
    CREATE INDEX IX_TicketComments_AuthorId ON dbo.TicketComments (AuthorId);
END
GO

IF OBJECT_ID(N'dbo.TicketAttachments', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TicketAttachments
    (
        Id             INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_TicketAttachments PRIMARY KEY,
        TicketId       INT                NOT NULL,
        UploadedById   NVARCHAR(450)      NOT NULL,
        FileName       NVARCHAR(255)      NOT NULL,
        StoredFileName NVARCHAR(100)      NOT NULL,
        ContentType    NVARCHAR(100)      NOT NULL,
        FileSizeBytes  BIGINT             NOT NULL,
        CreatedAtUtc   DATETIME2(7)       NOT NULL CONSTRAINT DF_TicketAttachments_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT FK_TicketAttachments_Tickets FOREIGN KEY (TicketId) REFERENCES dbo.Tickets (Id) ON DELETE CASCADE,
        CONSTRAINT FK_TicketAttachments_Uploader FOREIGN KEY (UploadedById) REFERENCES dbo.AspNetUsers (Id),
        CONSTRAINT UQ_TicketAttachments_StoredFileName UNIQUE (StoredFileName),
        CONSTRAINT CK_TicketAttachments_FileSizeBytes CHECK (FileSizeBytes > 0)
    );

    CREATE INDEX IX_TicketAttachments_TicketId ON dbo.TicketAttachments (TicketId);
    CREATE INDEX IX_TicketAttachments_UploadedById ON dbo.TicketAttachments (UploadedById);
END
GO

IF OBJECT_ID(N'dbo.Notifications', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Notifications
    (
        Id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Notifications PRIMARY KEY,
        UserId       NVARCHAR(450)     NOT NULL,
        TicketId     INT               NULL,
        Type         TINYINT           NOT NULL,
        Title        NVARCHAR(160)     NOT NULL,
        Message      NVARCHAR(400)     NOT NULL,
        Target       TINYINT           NULL,
        DedupeKey    NVARCHAR(200)     NULL,
        IsRead       BIT               NOT NULL CONSTRAINT DF_Notifications_IsRead DEFAULT (0),
        ReadAtUtc    DATETIME2(7)      NULL,
        CreatedAtUtc DATETIME2(7)      NOT NULL CONSTRAINT DF_Notifications_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT FK_Notifications_User FOREIGN KEY (UserId) REFERENCES dbo.AspNetUsers (Id) ON DELETE CASCADE,
        CONSTRAINT FK_Notifications_Ticket FOREIGN KEY (TicketId) REFERENCES dbo.Tickets (Id) ON DELETE CASCADE,
        CONSTRAINT CK_Notifications_Type CHECK (Type BETWEEN 1 AND 6),
        CONSTRAINT CK_Notifications_Target CHECK (Target IS NULL OR Target IN (1, 2))
    );

    CREATE INDEX IX_Notifications_UserId_CreatedAtUtc ON dbo.Notifications (UserId, CreatedAtUtc DESC);
    CREATE INDEX IX_Notifications_UserId_Unread ON dbo.Notifications (UserId) WHERE IsRead = 0;
    CREATE INDEX IX_Notifications_TicketId ON dbo.Notifications (TicketId);
    -- SLA alerts are generated on a schedule; the dedupe key makes sure each alert is written once.
    CREATE UNIQUE INDEX UX_Notifications_DedupeKey ON dbo.Notifications (DedupeKey) WHERE DedupeKey IS NOT NULL;
END
GO

IF OBJECT_ID(N'dbo.BusinessHoursSettings', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.BusinessHoursSettings
    (
        Id           TINYINT       NOT NULL CONSTRAINT PK_BusinessHoursSettings PRIMARY KEY,
        IsEnabled    BIT           NOT NULL CONSTRAINT DF_BusinessHoursSettings_IsEnabled DEFAULT (1),
        TimeZoneId   NVARCHAR(100) NOT NULL CONSTRAINT DF_BusinessHoursSettings_TimeZoneId DEFAULT (N'UTC'),
        UpdatedAtUtc DATETIME2(7)  NULL,
        CONSTRAINT CK_BusinessHoursSettings_SingleRow CHECK (Id = 1)
    );
END
GO

-- Working window per weekday: DayOfWeek 0 = Sunday ... 6 = Saturday.
-- Closed days keep NULL times; working days need a start before the end.
IF OBJECT_ID(N'dbo.BusinessHours', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.BusinessHours
    (
        DayOfWeek    TINYINT      NOT NULL CONSTRAINT PK_BusinessHours PRIMARY KEY,
        IsWorkingDay BIT          NOT NULL CONSTRAINT DF_BusinessHours_IsWorkingDay DEFAULT (0),
        StartTime    TIME(0)      NULL,
        EndTime      TIME(0)      NULL,
        UpdatedAtUtc DATETIME2(7) NULL,
        CONSTRAINT CK_BusinessHours_DayOfWeek CHECK (DayOfWeek BETWEEN 0 AND 6),
        CONSTRAINT CK_BusinessHours_Window CHECK (
            (IsWorkingDay = 0 AND StartTime IS NULL AND EndTime IS NULL)
            OR (IsWorkingDay = 1 AND StartTime IS NOT NULL AND EndTime IS NOT NULL AND StartTime < EndTime)
        )
    );
END
GO

IF OBJECT_ID(N'dbo.BusinessHolidays', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.BusinessHolidays
    (
        Id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_BusinessHolidays PRIMARY KEY,
        HolidayDate  DATE              NOT NULL,
        Name         NVARCHAR(120)     NOT NULL,
        CreatedAtUtc DATETIME2(7)      NOT NULL CONSTRAINT DF_BusinessHolidays_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT CK_BusinessHolidays_Name CHECK (LEN(LTRIM(RTRIM(Name))) > 0)
    );

    CREATE UNIQUE INDEX UX_BusinessHolidays_HolidayDate ON dbo.BusinessHolidays (HolidayDate);
END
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
IF OBJECT_ID(N'dbo.CannedResponses', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CannedResponses
    (
        Id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_CannedResponses PRIMARY KEY,
        Title        NVARCHAR(120)     NOT NULL,
        Body         NVARCHAR(MAX)     NOT NULL,
        IsActive     BIT               NOT NULL CONSTRAINT DF_CannedResponses_IsActive DEFAULT (1),
        CreatedById  NVARCHAR(450)     NULL,
        CreatedAtUtc DATETIME2(7)      NOT NULL CONSTRAINT DF_CannedResponses_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        UpdatedAtUtc DATETIME2(7)      NULL,
        CONSTRAINT FK_CannedResponses_CreatedBy FOREIGN KEY (CreatedById) REFERENCES dbo.AspNetUsers (Id),
        CONSTRAINT CK_CannedResponses_Title CHECK (LEN(LTRIM(RTRIM(Title))) > 0),
        CONSTRAINT CK_CannedResponses_Body CHECK (LEN(LTRIM(RTRIM(Body))) > 0)
    );

    CREATE INDEX IX_CannedResponses_IsActive_Title ON dbo.CannedResponses (IsActive, Title);
END
GO
IF OBJECT_ID(N'dbo.KnowledgeArticles', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.KnowledgeArticles
    (
        Id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_KnowledgeArticles PRIMARY KEY,
        Title        NVARCHAR(200)     NOT NULL,
        Summary      NVARCHAR(500)     NULL,
        Body         NVARCHAR(MAX)     NOT NULL,
        CategoryId   INT               NULL,
        Status       TINYINT           NOT NULL CONSTRAINT DF_KnowledgeArticles_Status DEFAULT (1),
        AuthorId     NVARCHAR(450)     NULL,
        PublishedAtUtc DATETIME2(7)    NULL,
        CreatedAtUtc DATETIME2(7)      NOT NULL CONSTRAINT DF_KnowledgeArticles_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        UpdatedAtUtc DATETIME2(7)      NULL,
        CONSTRAINT FK_KnowledgeArticles_Category FOREIGN KEY (CategoryId) REFERENCES dbo.Categories (Id),
        CONSTRAINT FK_KnowledgeArticles_Author FOREIGN KEY (AuthorId) REFERENCES dbo.AspNetUsers (Id),
        CONSTRAINT CK_KnowledgeArticles_Title CHECK (LEN(LTRIM(RTRIM(Title))) > 0),
        CONSTRAINT CK_KnowledgeArticles_Body CHECK (LEN(LTRIM(RTRIM(Body))) > 0),
        CONSTRAINT CK_KnowledgeArticles_Status CHECK (Status IN (1, 2))
    );

    CREATE INDEX IX_KnowledgeArticles_Status_PublishedAtUtc ON dbo.KnowledgeArticles (Status, PublishedAtUtc DESC, Id DESC);
    CREATE INDEX IX_KnowledgeArticles_CategoryId ON dbo.KnowledgeArticles (CategoryId);
END
GO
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
        TriggerType    TINYINT           NOT NULL,
        SlaTarget      TINYINT           NOT NULL,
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

GO

IF OBJECT_ID(N'dbo.TicketSatisfactions', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TicketSatisfactions
    (
        Id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_TicketSatisfactions PRIMARY KEY,
        TicketId     INT               NOT NULL,
        RequesterId  NVARCHAR(450)     NOT NULL,
        Rating       TINYINT           NOT NULL,
        Comment      NVARCHAR(1000)    NULL,
        CreatedAtUtc DATETIME2(7)      NOT NULL CONSTRAINT DF_TicketSatisfactions_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT FK_TicketSatisfactions_Ticket FOREIGN KEY (TicketId) REFERENCES dbo.Tickets (Id) ON DELETE CASCADE,
        CONSTRAINT FK_TicketSatisfactions_Requester FOREIGN KEY (RequesterId) REFERENCES dbo.AspNetUsers (Id),
        CONSTRAINT CK_TicketSatisfactions_Rating CHECK (Rating BETWEEN 1 AND 5)
    );

    CREATE UNIQUE INDEX UX_TicketSatisfactions_TicketId ON dbo.TicketSatisfactions (TicketId);
    CREATE INDEX IX_TicketSatisfactions_RequesterId ON dbo.TicketSatisfactions (RequesterId, CreatedAtUtc DESC);
END
GO

GO

IF OBJECT_ID(N'dbo.TicketLinks', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TicketLinks
    (
        Id             INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_TicketLinks PRIMARY KEY,
        SourceTicketId INT               NOT NULL,
        TargetTicketId INT               NOT NULL,
        LinkType       TINYINT           NOT NULL CONSTRAINT DF_TicketLinks_LinkType DEFAULT (1),
        CreatedById    NVARCHAR(450)     NULL,
        CreatedAtUtc   DATETIME2(7)      NOT NULL CONSTRAINT DF_TicketLinks_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT FK_TicketLinks_Source FOREIGN KEY (SourceTicketId) REFERENCES dbo.Tickets (Id) ON DELETE CASCADE,
        CONSTRAINT FK_TicketLinks_Target FOREIGN KEY (TargetTicketId) REFERENCES dbo.Tickets (Id) ON DELETE NO ACTION,
        CONSTRAINT FK_TicketLinks_CreatedBy FOREIGN KEY (CreatedById) REFERENCES dbo.AspNetUsers (Id),
        CONSTRAINT CK_TicketLinks_Different CHECK (SourceTicketId <> TargetTicketId),
        CONSTRAINT CK_TicketLinks_Type CHECK (LinkType IN (1, 2))
    );

    CREATE INDEX IX_TicketLinks_Source ON dbo.TicketLinks (SourceTicketId);
    CREATE INDEX IX_TicketLinks_Target ON dbo.TicketLinks (TargetTicketId);
    CREATE UNIQUE INDEX UX_TicketLinks_Pair ON dbo.TicketLinks (SourceTicketId, TargetTicketId, LinkType);
END
GO
