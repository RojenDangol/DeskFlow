-- Catalog copy of dbo.sp_TicketLink_Create
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/014_AddTicketLinks.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TicketLink_Create
    @SourceTicketId INT,
    @TargetTicketId INT,
    @LinkType       TINYINT = 1,
    @CreatedById    NVARCHAR(450) = NULL,
    @Id             INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @SourceTicketId = @TargetTicketId
    BEGIN
        RAISERROR(N'A ticket cannot be linked to itself.', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Tickets WHERE Id = @SourceTicketId) OR NOT EXISTS (SELECT 1 FROM dbo.Tickets WHERE Id = @TargetTicketId)
    BEGIN
        RAISERROR(N'One or both tickets do not exist.', 16, 1);
        RETURN;
    END

    IF @LinkType NOT IN (1, 2)
    BEGIN
        RAISERROR(N'Invalid link type.', 16, 1);
        RETURN;
    END

    -- Check if link already exists in either direction for this type
    IF EXISTS (
        SELECT 1 FROM dbo.TicketLinks 
        WHERE LinkType = @LinkType 
          AND ((SourceTicketId = @SourceTicketId AND TargetTicketId = @TargetTicketId)
            OR (SourceTicketId = @TargetTicketId AND TargetTicketId = @SourceTicketId))
    )
    BEGIN
        RAISERROR(N'These tickets are already linked with this link type.', 16, 1);
        RETURN;
    END

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO dbo.TicketLinks (SourceTicketId, TargetTicketId, LinkType, CreatedById)
        VALUES (@SourceTicketId, @TargetTicketId, @LinkType, @CreatedById);

        SET @Id = CAST(SCOPE_IDENTITY() AS INT);

        -- Audit logs on both source and target
        DECLARE @SourceNum NVARCHAR(50) = (SELECT TicketNumber FROM dbo.Tickets WHERE Id = @SourceTicketId);
        DECLARE @TargetNum NVARCHAR(50) = (SELECT TicketNumber FROM dbo.Tickets WHERE Id = @TargetTicketId);
        DECLARE @TypeName NVARCHAR(50) = CASE WHEN @LinkType = 2 THEN N'Duplicate of' else N'Related to' END;

        INSERT INTO dbo.TicketAuditLogs (TicketId, ActorId, EventType, Title, Details)
        VALUES (@SourceTicketId, @CreatedById, 1, N'Ticket linked', @TypeName + N' ' + @TargetNum);

        INSERT INTO dbo.TicketAuditLogs (TicketId, ActorId, EventType, Title, Details)
        VALUES (@TargetTicketId, @CreatedById, 1, N'Ticket linked', @TypeName + N' ' + @SourceNum);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO
