USE [DeskFlowDb];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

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
