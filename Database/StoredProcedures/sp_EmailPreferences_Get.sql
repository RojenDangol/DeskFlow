USE [DeskFlowDb];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_EmailPreferences_Get
    @UserId NVARCHAR(450)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.EmailPreferences WHERE UserId = @UserId)
    BEGIN
        INSERT INTO dbo.EmailPreferences (UserId, EmailOnTicketCreated, EmailOnTicketAssigned, EmailOnStatusChanged, EmailOnCommentAdded, EmailOnSlaAlert)
        VALUES (@UserId, 1, 1, 1, 1, 1);
    END

    SELECT
        UserId,
        EmailOnTicketCreated,
        EmailOnTicketAssigned,
        EmailOnStatusChanged,
        EmailOnCommentAdded,
        EmailOnSlaAlert,
        UpdatedAtUtc
    FROM dbo.EmailPreferences
    WHERE UserId = @UserId;
END;
GO
