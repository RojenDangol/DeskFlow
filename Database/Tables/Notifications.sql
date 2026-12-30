-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/001_CreateTables.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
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
