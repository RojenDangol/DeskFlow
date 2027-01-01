-- Catalog copy of dbo.TicketEscalationLogs
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/012_AddAssignmentAndEscalationRules.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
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
