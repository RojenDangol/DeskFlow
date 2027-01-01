-- Catalog copy of dbo.sp_TicketLink_GetByTicket
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/014_AddTicketLinks.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TicketLink_GetByTicket
    @TicketId INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        l.Id,
        l.SourceTicketId,
        l.TargetTicketId,
        l.LinkType,
        l.CreatedById,
        COALESCE(NULLIF(LTRIM(RTRIM(p.FullName)), N''), u.Email, u.UserName) AS CreatedByName,
        l.CreatedAtUtc,
        -- Related ticket details (whether source or target perspective)
        CASE WHEN l.SourceTicketId = @TicketId THEN t.Id ELSE s.Id END AS LinkedTicketId,
        CASE WHEN l.SourceTicketId = @TicketId THEN t.TicketNumber ELSE s.TicketNumber END AS LinkedTicketNumber,
        CASE WHEN l.SourceTicketId = @TicketId THEN t.Subject ELSE s.Subject END AS LinkedSubject,
        CASE WHEN l.SourceTicketId = @TicketId THEN t.Status ELSE s.Status END AS LinkedStatus,
        CASE WHEN l.SourceTicketId = @TicketId THEN t.Priority ELSE s.Priority END AS LinkedPriority
    FROM dbo.TicketLinks l
    INNER JOIN dbo.Tickets s ON s.Id = l.SourceTicketId
    INNER JOIN dbo.Tickets t ON t.Id = l.TargetTicketId
    LEFT JOIN dbo.AspNetUsers u ON u.Id = l.CreatedById
    LEFT JOIN dbo.UserProfiles p ON p.UserId = u.Id
    WHERE l.SourceTicketId = @TicketId OR l.TargetTicketId = @TicketId
    ORDER BY l.CreatedAtUtc DESC;
END
GO
