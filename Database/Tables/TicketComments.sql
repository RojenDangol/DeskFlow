-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/001_CreateTables.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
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
