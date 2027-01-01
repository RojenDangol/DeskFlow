-- Catalog copy of dbo.TicketLinks
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/014_AddTicketLinks.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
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
