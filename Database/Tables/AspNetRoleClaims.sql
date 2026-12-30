-- Identity table created by EF Core migration InitialIdentity
-- (src/DeskFlow.Infrastructure/Data/Migrations/20261229092413_InitialIdentity.cs).
-- Catalog copy; kept in sync with Database/Migrations/InitialIdentity/20261229092413_InitialIdentity.sql.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO

IF OBJECT_ID(N'dbo.AspNetRoleClaims', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.AspNetRoleClaims
    (
        Id         INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_AspNetRoleClaims PRIMARY KEY,
        RoleId     NVARCHAR(450)     NOT NULL,
        ClaimType  NVARCHAR(MAX)     NULL,
        ClaimValue NVARCHAR(MAX)     NULL,
        CONSTRAINT FK_AspNetRoleClaims_AspNetRoles_RoleId FOREIGN KEY (RoleId) REFERENCES dbo.AspNetRoles (Id) ON DELETE CASCADE
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_AspNetRoleClaims_RoleId' AND object_id = OBJECT_ID(N'dbo.AspNetRoleClaims'))
BEGIN
    CREATE INDEX IX_AspNetRoleClaims_RoleId ON dbo.AspNetRoleClaims (RoleId);
END
GO
