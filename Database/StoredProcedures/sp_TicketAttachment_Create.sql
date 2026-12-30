-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TicketAttachment_Create
    @TicketId       INT,
    @UploadedById   NVARCHAR(450),
    @FileName       NVARCHAR(255),
    @StoredFileName NVARCHAR(100),
    @ContentType    NVARCHAR(100),
    @FileSizeBytes  BIGINT,
    @Id             INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Tickets WHERE Id = @TicketId)
    BEGIN
        RAISERROR(N'Ticket was not found.', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.AspNetUsers WHERE Id = @UploadedById)
    BEGIN
        RAISERROR(N'Uploader was not found.', 16, 1);
        RETURN;
    END

    INSERT INTO dbo.TicketAttachments (TicketId, UploadedById, FileName, StoredFileName, ContentType, FileSizeBytes)
    VALUES (@TicketId, @UploadedById, @FileName, @StoredFileName, @ContentType, @FileSizeBytes);

    SET @Id = CAST(SCOPE_IDENTITY() AS INT);
END
GO
