USE [DeskFlowDb];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_EmailPreferences_Save
    @UserId                 NVARCHAR(450),
    @EmailOnTicketCreated   BIT,
    @EmailOnTicketAssigned  BIT,
    @EmailOnStatusChanged   BIT,
    @EmailOnCommentAdded    BIT,
    @EmailOnSlaAlert        BIT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.EmailPreferences WHERE UserId = @UserId)
    BEGIN
        UPDATE dbo.EmailPreferences
        SET EmailOnTicketCreated = @EmailOnTicketCreated,
            EmailOnTicketAssigned = @EmailOnTicketAssigned,
            EmailOnStatusChanged = @EmailOnStatusChanged,
            EmailOnCommentAdded = @EmailOnCommentAdded,
            EmailOnSlaAlert = @EmailOnSlaAlert,
            UpdatedAtUtc = SYSUTCDATETIME()
        WHERE UserId = @UserId;
    END
    ELSE
    BEGIN
        INSERT INTO dbo.EmailPreferences (UserId, EmailOnTicketCreated, EmailOnTicketAssigned, EmailOnStatusChanged, EmailOnCommentAdded, EmailOnSlaAlert, UpdatedAtUtc)
        VALUES (@UserId, @EmailOnTicketCreated, @EmailOnTicketAssigned, @EmailOnStatusChanged, @EmailOnCommentAdded, @EmailOnSlaAlert, SYSUTCDATETIME());
    END
END;
GO
