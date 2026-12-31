USE [DeskFlowDb];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_EmailSettings_Get
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (1)
        SmtpHost,
        SmtpPort,
        SmtpUsername,
        SmtpPassword,
        EnableSsl,
        SenderEmail,
        SenderName,
        IsEnabled,
        UpdatedAtUtc
    FROM dbo.EmailSettings
    WHERE Id = 1;
END;
GO
