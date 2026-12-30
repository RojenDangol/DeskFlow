-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_Category_Update
    @Id          INT,
    @Name        NVARCHAR(100),
    @Description NVARCHAR(500) = NULL,
    @IsActive    BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.Categories
    SET Name = @Name,
        Description = @Description,
        IsActive = @IsActive,
        UpdatedAtUtc = SYSUTCDATETIME()
    WHERE Id = @Id;

    RETURN @@ROWCOUNT;
END
GO
