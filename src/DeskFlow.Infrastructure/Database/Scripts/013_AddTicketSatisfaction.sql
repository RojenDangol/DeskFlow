-- Migration: 013_AddTicketSatisfaction
-- Purpose: add ticket satisfaction (CSAT) ratings/feedback submitted by requester after resolution.
-- Safe to run multiple times (idempotent guards).

USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO

IF OBJECT_ID(N'dbo.TicketSatisfactions', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TicketSatisfactions
    (
        Id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_TicketSatisfactions PRIMARY KEY,
        TicketId     INT               NOT NULL,
        RequesterId  NVARCHAR(450)     NOT NULL,
        Rating       TINYINT           NOT NULL,
        Comment      NVARCHAR(1000)    NULL,
        CreatedAtUtc DATETIME2(7)      NOT NULL CONSTRAINT DF_TicketSatisfactions_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT FK_TicketSatisfactions_Ticket FOREIGN KEY (TicketId) REFERENCES dbo.Tickets (Id) ON DELETE CASCADE,
        CONSTRAINT FK_TicketSatisfactions_Requester FOREIGN KEY (RequesterId) REFERENCES dbo.AspNetUsers (Id),
        CONSTRAINT CK_TicketSatisfactions_Rating CHECK (Rating BETWEEN 1 AND 5)
    );

    CREATE UNIQUE INDEX UX_TicketSatisfactions_TicketId ON dbo.TicketSatisfactions (TicketId);
    CREATE INDEX IX_TicketSatisfactions_RequesterId ON dbo.TicketSatisfactions (RequesterId, CreatedAtUtc DESC);
END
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
