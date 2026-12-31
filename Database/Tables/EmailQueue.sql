USE [DeskFlowDb];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = N'EmailQueue' AND schema_id = SCHEMA_ID(N'dbo'))
BEGIN
    CREATE TABLE dbo.EmailQueue (
        Id              INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_EmailQueue PRIMARY KEY,
        ToEmail         NVARCHAR(256)     NOT NULL,
        ToName          NVARCHAR(150)     NULL,
        Subject         NVARCHAR(300)     NOT NULL,
        Body            NVARCHAR(MAX)     NOT NULL,
        IsHtml          BIT               NOT NULL CONSTRAINT DF_EmailQueue_IsHtml DEFAULT (1),
        Status          NVARCHAR(20)      NOT NULL CONSTRAINT DF_EmailQueue_Status DEFAULT (N'Pending'),
        RetryCount      INT               NOT NULL CONSTRAINT DF_EmailQueue_Retry DEFAULT (0),
        ErrorMessage    NVARCHAR(MAX)     NULL,
        CreatedAtUtc    DATETIME2(7)      NOT NULL CONSTRAINT DF_EmailQueue_Created DEFAULT (SYSUTCDATETIME()),
        SentAtUtc       DATETIME2(7)      NULL
    );

    CREATE NONCLUSTERED INDEX IX_EmailQueue_Status_Created ON dbo.EmailQueue (Status, CreatedAtUtc);
END;
GO
