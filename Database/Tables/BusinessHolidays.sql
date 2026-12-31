-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/001_CreateTables.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
IF OBJECT_ID(N'dbo.BusinessHolidays', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.BusinessHolidays
    (
        Id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_BusinessHolidays PRIMARY KEY,
        HolidayDate  DATE              NOT NULL,
        Name         NVARCHAR(120)     NOT NULL,
        CreatedAtUtc DATETIME2(7)      NOT NULL CONSTRAINT DF_BusinessHolidays_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT CK_BusinessHolidays_Name CHECK (LEN(LTRIM(RTRIM(Name))) > 0)
    );

    CREATE UNIQUE INDEX UX_BusinessHolidays_HolidayDate ON dbo.BusinessHolidays (HolidayDate);
END
GO