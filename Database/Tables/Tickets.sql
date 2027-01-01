-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/001_CreateTables.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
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
        TotalPausedMinutes    INT               NOT NULL CONSTRAINT DF_Tickets_TotalPausedMinutes DEFAULT (0),
        PendingStartedAtUtc   DATETIME2(7)      NULL,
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
