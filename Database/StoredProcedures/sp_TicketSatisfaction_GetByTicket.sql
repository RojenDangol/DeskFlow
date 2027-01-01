-- Catalog copy of dbo.sp_TicketSatisfaction_GetByTicket
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/013_AddTicketSatisfaction.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TicketSatisfaction_GetByTicket
    @TicketId INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP (1)
        s.Id,
        s.TicketId,
        s.RequesterId,
        COALESCE(NULLIF(LTRIM(RTRIM(p.FullName)), N''), u.Email, u.UserName) AS RequesterName,
        s.Rating,
        s.Comment,
        s.CreatedAtUtc
    FROM dbo.TicketSatisfactions s
    LEFT JOIN dbo.AspNetUsers u ON u.Id = s.RequesterId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = u.Id
    WHERE s.TicketId = @TicketId;
END
GO
