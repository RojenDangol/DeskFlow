-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_Notification_MarkRead
    @Id     INT,
    @UserId NVARCHAR(450)
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.Notifications
    SET IsRead = 1,
        ReadAtUtc = ISNULL(ReadAtUtc, SYSUTCDATETIME())
    WHERE Id = @Id
      AND UserId = @UserId
      AND IsRead = 0;

    SELECT ISNULL(TicketId, 0) AS TicketId
    FROM dbo.Notifications
    WHERE Id = @Id
      AND UserId = @UserId;
END
GO
