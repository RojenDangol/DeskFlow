-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TicketAttachment_GetByTicket
    @TicketId INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        a.Id,
        a.TicketId,
        a.UploadedById,
        ISNULL(p.FullName, u.Email) AS UploadedByName,
        a.FileName,
        a.StoredFileName,
        a.ContentType,
        a.FileSizeBytes,
        a.CreatedAtUtc
    FROM dbo.TicketAttachments a
    INNER JOIN dbo.AspNetUsers u ON u.Id = a.UploadedById
    LEFT JOIN dbo.UserProfiles p ON p.UserId = a.UploadedById
    WHERE a.TicketId = @TicketId
    ORDER BY a.CreatedAtUtc, a.Id;
END
GO
