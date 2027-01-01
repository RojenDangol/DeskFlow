-- Catalog copy of dbo.sp_TicketLink_Delete
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/014_AddTicketLinks.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TicketLink_Delete
    @Id          INT,
    @ActorId     NVARCHAR(450) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @SourceId INT, @TargetId INT;
    SELECT @SourceId = SourceTicketId, @TargetId = TargetTicketId FROM dbo.TicketLinks WHERE Id = @Id;

    IF @SourceId IS NULL
    BEGIN
        RETURN 0;
    END

    BEGIN TRY
        BEGIN TRANSACTION;

        DELETE FROM dbo.TicketLinks WHERE Id = @Id;

        INSERT INTO dbo.TicketAuditLogs (TicketId, ActorId, EventType, Title, Details)
        VALUES (@SourceId, @ActorId, 1, N'Ticket link removed', N'Unlinked from ticket ID ' + CAST(@TargetId AS NVARCHAR(20)));

        INSERT INTO dbo.TicketAuditLogs (TicketId, ActorId, EventType, Title, Details)
        VALUES (@TargetId, @ActorId, 1, N'Ticket link removed', N'Unlinked from ticket ID ' + CAST(@SourceId AS NVARCHAR(20)));

        COMMIT TRANSACTION;
        RETURN 1;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO
