-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_Notification_GetForUser
    @UserId     NVARCHAR(450),
    @Take       INT = 20,
    @UnreadOnly BIT = 0
AS
BEGIN
    SET NOCOUNT ON;

    IF @Take IS NULL OR @Take < 1 SET @Take = 20;
    IF @Take > 100 SET @Take = 100;

    SELECT TOP (@Take)
        n.Id,
        n.UserId,
        n.TicketId,
        t.TicketNumber,
        t.Subject AS TicketSubject,
        n.Type,
        n.Title,
        n.Message,
        n.Target,
        n.IsRead,
        n.ReadAtUtc,
        n.CreatedAtUtc
    FROM dbo.Notifications n
    LEFT JOIN dbo.Tickets t ON t.Id = n.TicketId
    WHERE n.UserId = @UserId
      AND (@UnreadOnly = 0 OR n.IsRead = 0)
    ORDER BY n.CreatedAtUtc DESC, n.Id DESC;
END
GO
