-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TicketComment_GetByTicket
    @TicketId        INT,
    @IncludeInternal BIT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        c.Id,
        c.TicketId,
        c.AuthorId,
        ISNULL(p.FullName, u.Email) AS AuthorName,
        u.Email AS AuthorEmail,
        c.Body,
        c.IsInternal,
        c.CreatedAtUtc,
        c.UpdatedAtUtc
    FROM dbo.TicketComments c
    INNER JOIN dbo.AspNetUsers u ON u.Id = c.AuthorId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = c.AuthorId
    WHERE c.TicketId = @TicketId
      AND (@IncludeInternal = 1 OR c.IsInternal = 0)
    ORDER BY c.CreatedAtUtc, c.Id;
END
GO
