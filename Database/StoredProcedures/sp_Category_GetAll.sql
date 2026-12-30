-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_Category_GetAll
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Id, Name, Description, IsActive, CreatedAtUtc, UpdatedAtUtc
    FROM dbo.Categories
    ORDER BY Name;
END
GO
