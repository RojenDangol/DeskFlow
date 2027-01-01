-- Catalog copy of dbo.sp_AssignmentRule_Update
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/012_AddAssignmentAndEscalationRules.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_AssignmentRule_Update
    @Id         INT,
    @Name       NVARCHAR(120),
    @CategoryId INT = NULL,
    @Priority   TINYINT = NULL,
    @AssigneeId NVARCHAR(450),
    @SortOrder  INT = 100,
    @IsActive   BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    IF LEN(LTRIM(RTRIM(@Name))) = 0
    BEGIN
        RAISERROR(N'Rule name is required.', 16, 1);
        RETURN 0;
    END
    IF @AssigneeId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.AspNetUsers WHERE Id = @AssigneeId)
    BEGIN
        RAISERROR(N'Assignee was not found.', 16, 1);
        RETURN 0;
    END
    IF @CategoryId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE Id = @CategoryId)
    BEGIN
        RAISERROR(N'Category was not found.', 16, 1);
        RETURN 0;
    END
    IF @Priority IS NOT NULL AND @Priority NOT BETWEEN 1 AND 4
    BEGIN
        RAISERROR(N'Priority is invalid.', 16, 1);
        RETURN 0;
    END

    UPDATE dbo.AssignmentRules
    SET Name = LTRIM(RTRIM(@Name)),
        CategoryId = @CategoryId,
        Priority = @Priority,
        AssigneeId = @AssigneeId,
        SortOrder = @SortOrder,
        IsActive = @IsActive,
        UpdatedAtUtc = SYSUTCDATETIME()
    WHERE Id = @Id;

    RETURN @@ROWCOUNT;
END
GO
