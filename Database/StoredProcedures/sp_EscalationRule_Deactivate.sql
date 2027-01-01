-- Catalog copy of dbo.sp_EscalationRule_Deactivate
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/012_AddAssignmentAndEscalationRules.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_EscalationRule_Deactivate
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.EscalationRules SET IsActive = 0, UpdatedAtUtc = SYSUTCDATETIME() WHERE Id = @Id;
    RETURN @@ROWCOUNT;
END
GO
