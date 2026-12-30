-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_Category_Seed
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE Name = N'Hardware')
        INSERT INTO dbo.Categories (Name, Description, IsActive)
        VALUES (N'Hardware', N'Hardware and device related issues', 1);

    IF NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE Name = N'Software')
        INSERT INTO dbo.Categories (Name, Description, IsActive)
        VALUES (N'Software', N'Application and software related issues', 1);

    IF NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE Name = N'Network')
        INSERT INTO dbo.Categories (Name, Description, IsActive)
        VALUES (N'Network', N'Connectivity and network related issues', 1);
END
GO
