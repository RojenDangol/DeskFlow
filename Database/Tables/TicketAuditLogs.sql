-- Catalog copy of dbo.TicketAuditLogs
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/008_AddTicketAuditLogs.sql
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
