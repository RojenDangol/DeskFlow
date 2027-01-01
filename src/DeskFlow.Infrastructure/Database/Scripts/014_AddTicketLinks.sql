-- Migration: 014_AddTicketLinks
-- Purpose: add ticket linking (related tickets, duplicate tracking) for staff/agents/admins.
-- Safe to run multiple times (idempotent guards).

USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO

IF OBJECT_ID(N'dbo.TicketLinks', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TicketLinks
    (
        Id             INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_TicketLinks PRIMARY KEY,
        SourceTicketId INT               NOT NULL,
        TargetTicketId INT               NOT NULL,
        LinkType       TINYINT           NOT NULL CONSTRAINT DF_TicketLinks_LinkType DEFAULT (1), -- 1=Related, 2=Duplicate
        CreatedById    NVARCHAR(450)     NULL,
        CreatedAtUtc   DATETIME2(7)      NOT NULL CONSTRAINT DF_TicketLinks_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT FK_TicketLinks_Source FOREIGN KEY (SourceTicketId) REFERENCES dbo.Tickets (Id) ON DELETE CASCADE,
        CONSTRAINT FK_TicketLinks_Target FOREIGN KEY (TargetTicketId) REFERENCES dbo.Tickets (Id) ON DELETE NO ACTION, -- prevent cascade cycles on target
        CONSTRAINT FK_TicketLinks_CreatedBy FOREIGN KEY (CreatedById) REFERENCES dbo.AspNetUsers (Id),
        CONSTRAINT CK_TicketLinks_Different CHECK (SourceTicketId <> TargetTicketId),
        CONSTRAINT CK_TicketLinks_Type CHECK (LinkType IN (1, 2))
    );

    CREATE INDEX IX_TicketLinks_Source ON dbo.TicketLinks (SourceTicketId);
    CREATE INDEX IX_TicketLinks_Target ON dbo.TicketLinks (TargetTicketId);
    CREATE UNIQUE INDEX UX_TicketLinks_Pair ON dbo.TicketLinks (SourceTicketId, TargetTicketId, LinkType);
END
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
