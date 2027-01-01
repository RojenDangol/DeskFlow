-- Catalog copy of dbo.TicketSatisfactions
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/013_AddTicketSatisfaction.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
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
