-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/001_CreateTables.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
IF OBJECT_ID(N'dbo.TicketAttachments', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TicketAttachments
    (
        Id             INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_TicketAttachments PRIMARY KEY,
        TicketId       INT                NOT NULL,
        UploadedById   NVARCHAR(450)      NOT NULL,
        FileName       NVARCHAR(255)      NOT NULL,
        StoredFileName NVARCHAR(100)      NOT NULL,
        ContentType    NVARCHAR(100)      NOT NULL,
        FileSizeBytes  BIGINT             NOT NULL,
        CreatedAtUtc   DATETIME2(7)       NOT NULL CONSTRAINT DF_TicketAttachments_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT FK_TicketAttachments_Tickets FOREIGN KEY (TicketId) REFERENCES dbo.Tickets (Id) ON DELETE CASCADE,
        CONSTRAINT FK_TicketAttachments_Uploader FOREIGN KEY (UploadedById) REFERENCES dbo.AspNetUsers (Id),
        CONSTRAINT UQ_TicketAttachments_StoredFileName UNIQUE (StoredFileName),
        CONSTRAINT CK_TicketAttachments_FileSizeBytes CHECK (FileSizeBytes > 0)
    );

    CREATE INDEX IX_TicketAttachments_TicketId ON dbo.TicketAttachments (TicketId);
    CREATE INDEX IX_TicketAttachments_UploadedById ON dbo.TicketAttachments (UploadedById);
END
GO
