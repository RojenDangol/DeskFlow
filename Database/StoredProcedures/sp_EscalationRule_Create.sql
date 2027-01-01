-- Catalog copy of dbo.sp_EscalationRule_Create
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/012_AddAssignmentAndEscalationRules.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_EscalationRule_Create
    @Name           NVARCHAR(120),
    @TriggerType    TINYINT,
    @SlaTarget      TINYINT,
    @CategoryId     INT = NULL,
    @Priority       TINYINT = NULL,
    @AssignToUserId NVARCHAR(450) = NULL,
    @SetPriority    TINYINT = NULL,
    @IsActive       BIT = 1,
    @Id             INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF LEN(LTRIM(RTRIM(@Name))) = 0 BEGIN RAISERROR(N'Rule name is required.', 16, 1); RETURN; END
    IF @TriggerType NOT IN (1, 2) BEGIN RAISERROR(N'Invalid trigger type.', 16, 1); RETURN; END
    IF @SlaTarget NOT IN (1, 2, 3) BEGIN RAISERROR(N'Invalid SLA target.', 16, 1); RETURN; END
    IF @AssignToUserId IS NULL AND @SetPriority IS NULL BEGIN RAISERROR(N'Select at least one escalation action.', 16, 1); RETURN; END
    IF @CategoryId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE Id = @CategoryId) BEGIN RAISERROR(N'Category was not found.', 16, 1); RETURN; END
    IF @AssignToUserId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.AspNetUsers WHERE Id = @AssignToUserId) BEGIN RAISERROR(N'Assign-to user was not found.', 16, 1); RETURN; END
    IF @Priority IS NOT NULL AND @Priority NOT BETWEEN 1 AND 4 BEGIN RAISERROR(N'Priority is invalid.', 16, 1); RETURN; END
    IF @SetPriority IS NOT NULL AND @SetPriority NOT BETWEEN 1 AND 4 BEGIN RAISERROR(N'Set priority is invalid.', 16, 1); RETURN; END

    INSERT INTO dbo.EscalationRules (Name, TriggerType, SlaTarget, CategoryId, Priority, AssignToUserId, SetPriority, IsActive)
    VALUES (LTRIM(RTRIM(@Name)), @TriggerType, @SlaTarget, @CategoryId, @Priority, @AssignToUserId, @SetPriority, @IsActive);
    SET @Id = CAST(SCOPE_IDENTITY() AS INT);
END
GO
