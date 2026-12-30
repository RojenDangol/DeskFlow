-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_Category_Create
    @Name        NVARCHAR(100),
    @Description NVARCHAR(500) = NULL,
    @Id          INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.Categories (Name, Description, IsActive)
    VALUES (@Name, @Description, 1);

    SET @Id = CAST(SCOPE_IDENTITY() AS INT);
END
GO
