-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_BusinessHoliday_Create
    @HolidayDate DATE,
    @Name        NVARCHAR(120),
    @Id          INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    SET @Name = LTRIM(RTRIM(ISNULL(@Name, N'')));

    IF @HolidayDate IS NULL
    BEGIN
        RAISERROR(N'A holiday date is required.', 16, 1);
        RETURN;
    END

    IF @Name = N''
    BEGIN
        RAISERROR(N'A holiday name is required.', 16, 1);
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.BusinessHolidays WHERE HolidayDate = @HolidayDate)
    BEGIN
        RAISERROR(N'A holiday already exists on this date.', 16, 1);
        RETURN;
    END

    INSERT INTO dbo.BusinessHolidays (HolidayDate, Name)
    VALUES (@HolidayDate, @Name);

    SET @Id = CAST(SCOPE_IDENTITY() AS INT);
END
GO