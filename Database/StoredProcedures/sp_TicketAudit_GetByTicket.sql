-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TicketAudit_GetByTicket
    @TicketId        INT,
    @IncludeInternal BIT = 0
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        a.Id,
        a.TicketId,
        a.ActorId,
        ISNULL(p.FullName, u.Email) AS ActorName,
        u.Email AS ActorEmail,
        a.EventType,
        a.Title,
        a.Details,
        a.CreatedAtUtc
    FROM dbo.TicketAuditLogs a
    LEFT JOIN dbo.AspNetUsers u ON u.Id = a.ActorId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = a.ActorId
    WHERE a.TicketId = @TicketId
      AND (@IncludeInternal = 1 OR a.EventType NOT IN (5, 7))
    ORDER BY a.CreatedAtUtc DESC, a.Id DESC;
END
GO

