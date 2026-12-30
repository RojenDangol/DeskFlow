-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/001_CreateTables.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
IF OBJECT_ID(N'dbo.Categories', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Categories
    (
        Id          INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Categories PRIMARY KEY,
        Name        NVARCHAR(100)     NOT NULL,
        Description NVARCHAR(500)     NULL,
        IsActive    BIT               NOT NULL CONSTRAINT DF_Categories_IsActive DEFAULT (1),
        CreatedAtUtc DATETIME2(7)     NOT NULL CONSTRAINT DF_Categories_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        UpdatedAtUtc DATETIME2(7)     NULL
    );

    CREATE UNIQUE INDEX UX_Categories_Name ON dbo.Categories (Name);
END
GO
