-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/001_CreateTables.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
IF OBJECT_ID(N'dbo.UserProfiles', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.UserProfiles
    (
        UserId       NVARCHAR(450)  NOT NULL CONSTRAINT PK_UserProfiles PRIMARY KEY,
        FullName     NVARCHAR(200)  NOT NULL,
        Department   NVARCHAR(100)  NULL,
        JobTitle     NVARCHAR(100)  NULL,
        IsActive     BIT            NOT NULL CONSTRAINT DF_UserProfiles_IsActive DEFAULT (1),
        CreatedAtUtc DATETIME2(7)   NOT NULL CONSTRAINT DF_UserProfiles_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        UpdatedAtUtc DATETIME2(7)   NULL,
        CONSTRAINT FK_UserProfiles_AspNetUsers FOREIGN KEY (UserId) REFERENCES dbo.AspNetUsers (Id) ON DELETE CASCADE
    );
END
GO
