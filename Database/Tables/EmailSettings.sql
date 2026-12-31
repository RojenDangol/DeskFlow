USE [DeskFlowDb];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = N'EmailSettings' AND schema_id = SCHEMA_ID(N'dbo'))
BEGIN
    CREATE TABLE dbo.EmailSettings (
        Id              INT             NOT NULL CONSTRAINT PK_EmailSettings PRIMARY KEY,
        SmtpHost        NVARCHAR(200)   NOT NULL,
        SmtpPort        INT             NOT NULL,
        SmtpUsername    NVARCHAR(200)   NULL,
        SmtpPassword    NVARCHAR(200)   NULL,
        EnableSsl       BIT             NOT NULL,
        SenderEmail     NVARCHAR(256)   NOT NULL,
        SenderName      NVARCHAR(150)   NOT NULL,
        IsEnabled       BIT             NOT NULL,
        UpdatedAtUtc    DATETIME2(7)    NOT NULL CONSTRAINT DF_EmailSettings_UpdatedAt DEFAULT (SYSUTCDATETIME())
    );

    INSERT INTO dbo.EmailSettings (Id, SmtpHost, SmtpPort, SmtpUsername, SmtpPassword, EnableSsl, SenderEmail, SenderName, IsEnabled)
    VALUES (1, N'localhost', 25, NULL, NULL, 0, N'helpdesk@deskflow.local', N'DeskFlow Helpdesk', 0);
END;
GO
