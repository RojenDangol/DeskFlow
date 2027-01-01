-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TicketAudit_Create
    @TicketId  INT,
    @ActorId   NVARCHAR(450) = NULL,
    @EventType TINYINT,
    @Title     NVARCHAR(200),
    @Details   NVARCHAR(1000) = NULL,
    @Id        INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Tickets WHERE Id = @TicketId)
    BEGIN
        RAISERROR(N'Ticket was not found.', 16, 1);
        RETURN;
    END

    IF @ActorId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.AspNetUsers WHERE Id = @ActorId)
    BEGIN
        SET @ActorId = NULL;
    END

    INSERT INTO dbo.TicketAuditLogs (TicketId, ActorId, EventType, Title, Details)
    VALUES (@TicketId, @ActorId, @EventType, LEFT(LTRIM(RTRIM(@Title)), 200), NULLIF(LTRIM(RTRIM(@Details)), N''));

    SET @Id = CAST(SCOPE_IDENTITY() AS INT);
END
GO

