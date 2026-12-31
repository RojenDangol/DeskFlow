USE [DeskFlowDb];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- 1. Global Email / SMTP Settings table
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = N'EmailSettings' AND schema_id = SCHEMA_ID(N'dbo'))
BEGIN
    CREATE TABLE dbo.EmailSettings (
        Id              INT             NOT NULL CONSTRAINT PK_EmailSettings PRIMARY KEY,
        SmtpHost        NVARCHAR(200)   NOT NULL,
        SmtpPort        INT             NOT NULL,
        SmtpUsername    NVARCHAR(200)   NULL,
        SmtpPassword    NVARCHAR(200)   NULL,
        EnableSsl       BIT             NOT NULL,
        SenderEmail     NVARCHAR(256)   NOT NULL,
        SenderName      NVARCHAR(150)   NOT NULL,
        IsEnabled       BIT             NOT NULL,
        UpdatedAtUtc    DATETIME2(7)    NOT NULL CONSTRAINT DF_EmailSettings_UpdatedAt DEFAULT (SYSUTCDATETIME())
    );

    INSERT INTO dbo.EmailSettings (Id, SmtpHost, SmtpPort, SmtpUsername, SmtpPassword, EnableSsl, SenderEmail, SenderName, IsEnabled)
    VALUES (1, N'localhost', 25, NULL, NULL, 0, N'helpdesk@deskflow.local', N'DeskFlow Helpdesk', 0);
END;
GO

-- 2. User Email Preferences table
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = N'EmailPreferences' AND schema_id = SCHEMA_ID(N'dbo'))
BEGIN
    CREATE TABLE dbo.EmailPreferences (
        UserId                  NVARCHAR(450)   NOT NULL CONSTRAINT PK_EmailPreferences PRIMARY KEY,
        EmailOnTicketCreated    BIT             NOT NULL CONSTRAINT DF_EmailPref_Created DEFAULT (1),
        EmailOnTicketAssigned   BIT             NOT NULL CONSTRAINT DF_EmailPref_Assigned DEFAULT (1),
        EmailOnStatusChanged    BIT             NOT NULL CONSTRAINT DF_EmailPref_Status DEFAULT (1),
        EmailOnCommentAdded     BIT             NOT NULL CONSTRAINT DF_EmailPref_Comment DEFAULT (1),
        EmailOnSlaAlert         BIT             NOT NULL CONSTRAINT DF_EmailPref_Sla DEFAULT (1),
        UpdatedAtUtc            DATETIME2(7)    NOT NULL CONSTRAINT DF_EmailPref_UpdatedAt DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT FK_EmailPreferences_User FOREIGN KEY (UserId) REFERENCES dbo.AspNetUsers(Id) ON DELETE CASCADE
    );
END;
GO

-- 3. Email Outbox Queue table
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = N'EmailQueue' AND schema_id = SCHEMA_ID(N'dbo'))
BEGIN
    CREATE TABLE dbo.EmailQueue (
        Id              INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_EmailQueue PRIMARY KEY,
        ToEmail         NVARCHAR(256)     NOT NULL,
        ToName          NVARCHAR(150)     NULL,
        Subject         NVARCHAR(300)     NOT NULL,
        Body            NVARCHAR(MAX)     NOT NULL,
        IsHtml          BIT               NOT NULL CONSTRAINT DF_EmailQueue_IsHtml DEFAULT (1),
        Status          NVARCHAR(20)      NOT NULL CONSTRAINT DF_EmailQueue_Status DEFAULT (N'Pending'), -- Pending, Sent, Failed
        RetryCount      INT               NOT NULL CONSTRAINT DF_EmailQueue_Retry DEFAULT (0),
        ErrorMessage    NVARCHAR(MAX)     NULL,
        CreatedAtUtc    DATETIME2(7)      NOT NULL CONSTRAINT DF_EmailQueue_Created DEFAULT (SYSUTCDATETIME()),
        SentAtUtc       DATETIME2(7)      NULL
    );

    CREATE NONCLUSTERED INDEX IX_EmailQueue_Status_Created ON dbo.EmailQueue (Status, CreatedAtUtc);
END;
GO

-- Stored Procedures: EmailSettings
CREATE OR ALTER PROCEDURE dbo.sp_EmailSettings_Get
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (1)
        SmtpHost,
        SmtpPort,
        SmtpUsername,
        SmtpPassword,
        EnableSsl,
        SenderEmail,
        SenderName,
        IsEnabled,
        UpdatedAtUtc
    FROM dbo.EmailSettings
    WHERE Id = 1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_EmailSettings_Save
    @SmtpHost       NVARCHAR(200),
    @SmtpPort       INT,
    @SmtpUsername   NVARCHAR(200) = NULL,
    @SmtpPassword   NVARCHAR(200) = NULL,
    @EnableSsl      BIT,
    @SenderEmail    NVARCHAR(256),
    @SenderName     NVARCHAR(150),
    @IsEnabled      BIT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.EmailSettings
    SET SmtpHost = @SmtpHost,
        SmtpPort = @SmtpPort,
        SmtpUsername = @SmtpUsername,
        SmtpPassword = @SmtpPassword,
        EnableSsl = @EnableSsl,
        SenderEmail = @SenderEmail,
        SenderName = @SenderName,
        IsEnabled = @IsEnabled,
        UpdatedAtUtc = SYSUTCDATETIME()
    WHERE Id = 1;
END;
GO

-- Stored Procedures: EmailPreferences
CREATE OR ALTER PROCEDURE dbo.sp_EmailPreferences_Get
    @UserId NVARCHAR(450)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.EmailPreferences WHERE UserId = @UserId)
    BEGIN
        INSERT INTO dbo.EmailPreferences (UserId, EmailOnTicketCreated, EmailOnTicketAssigned, EmailOnStatusChanged, EmailOnCommentAdded, EmailOnSlaAlert)
        VALUES (@UserId, 1, 1, 1, 1, 1);
    END

    SELECT
        UserId,
        EmailOnTicketCreated,
        EmailOnTicketAssigned,
        EmailOnStatusChanged,
        EmailOnCommentAdded,
        EmailOnSlaAlert,
        UpdatedAtUtc
    FROM dbo.EmailPreferences
    WHERE UserId = @UserId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_EmailPreferences_Save
    @UserId                 NVARCHAR(450),
    @EmailOnTicketCreated   BIT,
    @EmailOnTicketAssigned  BIT,
    @EmailOnStatusChanged   BIT,
    @EmailOnCommentAdded    BIT,
    @EmailOnSlaAlert        BIT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.EmailPreferences WHERE UserId = @UserId)
    BEGIN
        UPDATE dbo.EmailPreferences
        SET EmailOnTicketCreated = @EmailOnTicketCreated,
            EmailOnTicketAssigned = @EmailOnTicketAssigned,
            EmailOnStatusChanged = @EmailOnStatusChanged,
            EmailOnCommentAdded = @EmailOnCommentAdded,
            EmailOnSlaAlert = @EmailOnSlaAlert,
            UpdatedAtUtc = SYSUTCDATETIME()
        WHERE UserId = @UserId;
    END
    ELSE
    BEGIN
        INSERT INTO dbo.EmailPreferences (UserId, EmailOnTicketCreated, EmailOnTicketAssigned, EmailOnStatusChanged, EmailOnCommentAdded, EmailOnSlaAlert, UpdatedAtUtc)
        VALUES (@UserId, @EmailOnTicketCreated, @EmailOnTicketAssigned, @EmailOnStatusChanged, @EmailOnCommentAdded, @EmailOnSlaAlert, SYSUTCDATETIME());
    END
END;
GO

-- Stored Procedures: EmailQueue
CREATE OR ALTER PROCEDURE dbo.sp_EmailQueue_Enqueue
    @ToEmail        NVARCHAR(256),
    @ToName         NVARCHAR(150) = NULL,
    @Subject        NVARCHAR(300),
    @Body           NVARCHAR(MAX),
    @IsHtml         BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.EmailQueue (ToEmail, ToName, Subject, Body, IsHtml, Status, CreatedAtUtc)
    VALUES (@ToEmail, @ToName, @Subject, @Body, @IsHtml, N'Pending', SYSUTCDATETIME());
    
    SELECT SCOPE_IDENTITY() AS Id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_EmailQueue_GetPending
    @BatchSize INT = 20
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (@BatchSize)
        Id,
        ToEmail,
        ToName,
        Subject,
        Body,
        IsHtml,
        Status,
        RetryCount,
        ErrorMessage,
        CreatedAtUtc,
        SentAtUtc
    FROM dbo.EmailQueue
    WHERE Status = N'Pending' OR (Status = N'Failed' AND RetryCount < 3)
    ORDER BY CreatedAtUtc ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_EmailQueue_MarkSent
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.EmailQueue
    SET Status = N'Sent',
        SentAtUtc = SYSUTCDATETIME()
    WHERE Id = @Id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_EmailQueue_MarkFailed
    @Id             INT,
    @ErrorMessage   NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.EmailQueue
    SET Status = N'Failed',
        RetryCount = RetryCount + 1,
        ErrorMessage = @ErrorMessage
    WHERE Id = @Id;
END;
GO
