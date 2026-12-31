USE [DeskFlowDb];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_EmailSettings_Save
    @SmtpHost       NVARCHAR(200),
    @SmtpPort       INT,
    @SmtpUsername   NVARCHAR(200) = NULL,
    @SmtpPassword   NVARCHAR(200) = NULL,
    @EnableSsl      BIT,
    @SenderEmail    NVARCHAR(256),
    @SenderName     NVARCHAR(150),
    @IsEnabled      BIT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.EmailSettings
    SET SmtpHost = @SmtpHost,
        SmtpPort = @SmtpPort,
        SmtpUsername = @SmtpUsername,
        SmtpPassword = @SmtpPassword,
        EnableSsl = @EnableSsl,
        SenderEmail = @SenderEmail,
        SenderName = @SenderName,
        IsEnabled = @IsEnabled,
        UpdatedAtUtc = SYSUTCDATETIME()
    WHERE Id = 1;
END;
GO
