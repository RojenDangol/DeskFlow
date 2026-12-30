-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/001_CreateTables.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
IF OBJECT_ID(N'dbo.SlaPolicies', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.SlaPolicies
    (
        Id                   INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_SlaPolicies PRIMARY KEY,
        Name                 NVARCHAR(100)     NOT NULL,
        Priority             TINYINT           NOT NULL,
        FirstResponseMinutes INT                NOT NULL,
        ResolutionMinutes    INT                NOT NULL,
        IsActive             BIT                NOT NULL CONSTRAINT DF_SlaPolicies_IsActive DEFAULT (1),
        CreatedAtUtc         DATETIME2(7)       NOT NULL CONSTRAINT DF_SlaPolicies_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        UpdatedAtUtc         DATETIME2(7)       NULL,
        CONSTRAINT CK_SlaPolicies_Priority CHECK (Priority BETWEEN 1 AND 4),
        CONSTRAINT CK_SlaPolicies_FirstResponseMinutes CHECK (FirstResponseMinutes > 0),
        CONSTRAINT CK_SlaPolicies_ResolutionMinutes CHECK (ResolutionMinutes > 0)
    );

    CREATE UNIQUE INDEX UX_SlaPolicies_Name ON dbo.SlaPolicies (Name);
    CREATE UNIQUE INDEX UX_SlaPolicies_Priority_Active ON dbo.SlaPolicies (Priority) WHERE IsActive = 1;
END
GO
