USE [DeskFlowDb];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = N'UserNotificationPreferences' AND schema_id = SCHEMA_ID(N'dbo'))
BEGIN
    CREATE TABLE dbo.UserNotificationPreferences (
        UserId                  NVARCHAR(450)   NOT NULL CONSTRAINT PK_UserNotificationPreferences PRIMARY KEY,
        EmailOnTicketCreated    BIT             NOT NULL CONSTRAINT DF_UNP_TicketCreated DEFAULT (1),
        EmailOnTicketAssigned   BIT             NOT NULL CONSTRAINT DF_UNP_TicketAssigned DEFAULT (1),
        EmailOnStatusChanged    BIT             NOT NULL CONSTRAINT DF_UNP_StatusChanged DEFAULT (1),
        EmailOnCommentAdded     BIT             NOT NULL CONSTRAINT DF_UNP_CommentAdded DEFAULT (1),
        EmailOnSlaAlert         BIT             NOT NULL CONSTRAINT DF_UNP_SlaAlert DEFAULT (1),
        UpdatedAtUtc            DATETIME2(7)    NOT NULL CONSTRAINT DF_UNP_UpdatedAtUtc DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT FK_UNP_AspNetUsers FOREIGN KEY (UserId) REFERENCES dbo.AspNetUsers(Id) ON DELETE CASCADE
    );
END
GO
