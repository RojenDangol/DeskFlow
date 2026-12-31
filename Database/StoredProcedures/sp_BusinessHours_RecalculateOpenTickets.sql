-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_BusinessHours_RecalculateOpenTickets
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @OpenTickets TABLE
    (
        Id                   INT           NOT NULL PRIMARY KEY,
        CreatedAtUtc         DATETIME2(7)  NOT NULL,
        FirstResponseMinutes INT           NOT NULL,
        ResolutionMinutes    INT           NOT NULL
    );

    INSERT INTO @OpenTickets (Id, CreatedAtUtc, FirstResponseMinutes, ResolutionMinutes)
    SELECT t.Id, t.CreatedAtUtc, p.FirstResponseMinutes, p.ResolutionMinutes
    FROM dbo.Tickets t
    INNER JOIN dbo.SlaPolicies p ON p.Id = t.SlaPolicyId
    WHERE t.ResolvedAtUtc IS NULL;

    DECLARE @Id INT;
    DECLARE @CreatedAtUtc DATETIME2(7);
    DECLARE @FirstResponseMinutes INT;
    DECLARE @ResolutionMinutes INT;
    DECLARE @FirstResponseDueAtUtc DATETIME2(7);
    DECLARE @ResolutionDueAtUtc DATETIME2(7);
    DECLARE @Updated INT = 0;

    DECLARE TicketCursor CURSOR LOCAL FAST_FORWARD FOR
        SELECT Id, CreatedAtUtc, FirstResponseMinutes, ResolutionMinutes
        FROM @OpenTickets
        ORDER BY Id;

    OPEN TicketCursor;
    FETCH NEXT FROM TicketCursor INTO @Id, @CreatedAtUtc, @FirstResponseMinutes, @ResolutionMinutes;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        EXEC dbo.sp_BusinessHours_AddMinutes
            @StartUtc = @CreatedAtUtc,
            @Minutes = @FirstResponseMinutes,
            @ResultUtc = @FirstResponseDueAtUtc OUTPUT;

        EXEC dbo.sp_BusinessHours_AddMinutes
            @StartUtc = @CreatedAtUtc,
            @Minutes = @ResolutionMinutes,
            @ResultUtc = @ResolutionDueAtUtc OUTPUT;

        UPDATE dbo.Tickets
        SET FirstResponseDueAtUtc = @FirstResponseDueAtUtc,
            ResolutionDueAtUtc = @ResolutionDueAtUtc,
            UpdatedAtUtc = SYSUTCDATETIME()
        WHERE Id = @Id
          AND (FirstResponseDueAtUtc <> @FirstResponseDueAtUtc OR ResolutionDueAtUtc <> @ResolutionDueAtUtc);

        SET @Updated += @@ROWCOUNT;

        FETCH NEXT FROM TicketCursor INTO @Id, @CreatedAtUtc, @FirstResponseMinutes, @ResolutionMinutes;
    END

    CLOSE TicketCursor;
    DEALLOCATE TicketCursor;

    SELECT @Updated AS Updated;
END
GO