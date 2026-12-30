-- Migration 004: first-response tracking for SLA reporting.
--
-- Adds dbo.Tickets.FirstRespondedAtUtc (set by sp_TicketComment_Create when staff post the first
-- public reply) and backfills it for existing tickets from the earliest public comment written by
-- an Administrator or Agent.
--
-- Idempotent: safe to re-run. A no-op on databases created from the current 001_CreateTables.sql.
-- Existing databases: run this script, then re-run 002_CreateStoredProcedures.sql.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO

IF COL_LENGTH(N'dbo.Tickets', N'FirstRespondedAtUtc') IS NULL
BEGIN
    ALTER TABLE dbo.Tickets ADD FirstRespondedAtUtc DATETIME2(7) NULL;
END
GO

IF COL_LENGTH(N'dbo.Tickets', N'FirstRespondedAtUtc') IS NOT NULL
BEGIN
    UPDATE t
    SET FirstRespondedAtUtc = fc.FirstRespondedAtUtc
    FROM dbo.Tickets t
    CROSS APPLY
    (
        SELECT MIN(c.CreatedAtUtc) AS FirstRespondedAtUtc
        FROM dbo.TicketComments c
        INNER JOIN dbo.AspNetUserRoles ur ON ur.UserId = c.AuthorId
        INNER JOIN dbo.AspNetRoles r ON r.Id = ur.RoleId
        WHERE c.TicketId = t.Id
          AND c.IsInternal = 0
          AND r.NormalizedName IN (N'ADMINISTRATOR', N'AGENT')
    ) fc
    WHERE t.FirstRespondedAtUtc IS NULL
      AND fc.FirstRespondedAtUtc IS NOT NULL;
END
GO
