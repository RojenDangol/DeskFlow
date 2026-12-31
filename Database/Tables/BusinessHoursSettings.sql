-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/001_CreateTables.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
IF OBJECT_ID(N'dbo.BusinessHoursSettings', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.BusinessHoursSettings
    (
        Id           TINYINT       NOT NULL CONSTRAINT PK_BusinessHoursSettings PRIMARY KEY,
        IsEnabled    BIT           NOT NULL CONSTRAINT DF_BusinessHoursSettings_IsEnabled DEFAULT (1),
        TimeZoneId   NVARCHAR(100) NOT NULL CONSTRAINT DF_BusinessHoursSettings_TimeZoneId DEFAULT (N'UTC'),
        UpdatedAtUtc DATETIME2(7)  NULL,
        CONSTRAINT CK_BusinessHoursSettings_SingleRow CHECK (Id = 1)
    );
END
GO