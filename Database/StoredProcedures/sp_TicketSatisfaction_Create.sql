-- Catalog copy of dbo.sp_TicketSatisfaction_Create
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/013_AddTicketSatisfaction.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TicketSatisfaction_Create
    @TicketId    INT,
    @RequesterId NVARCHAR(450),
    @Rating      TINYINT,
    @Comment     NVARCHAR(1000) = NULL,
    @Id          INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Tickets WHERE Id = @TicketId)
    BEGIN
        RAISERROR(N'Ticket not found.', 16, 1);
        RETURN;
    END

    IF @Rating < 1 OR @Rating > 5
    BEGIN
        RAISERROR(N'Rating must be between 1 and 5.', 16, 1);
        RETURN;
    END

    DECLARE @TicketRequesterId NVARCHAR(450);
    DECLARE @Status TINYINT;
    SELECT @TicketRequesterId = RequesterId, @Status = Status FROM dbo.Tickets WHERE Id = @TicketId;

    IF @TicketRequesterId <> @RequesterId
    BEGIN
        RAISERROR(N'Only the ticket requester can submit feedback for this ticket.', 16, 1);
        RETURN;
    END

    IF @Status NOT IN (5, 6) -- Resolved, Closed
    BEGIN
        RAISERROR(N'Feedback can only be submitted after the ticket is resolved or closed.', 16, 1);
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.TicketSatisfactions WHERE TicketId = @TicketId)
    BEGIN
        RAISERROR(N'Feedback has already been submitted for this ticket.', 16, 1);
        RETURN;
    END

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO dbo.TicketSatisfactions (TicketId, RequesterId, Rating, Comment)
        VALUES (@TicketId, @RequesterId, @Rating, NULLIF(LTRIM(RTRIM(@Comment)), N''));

        SET @Id = CAST(SCOPE_IDENTITY() AS INT);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO
