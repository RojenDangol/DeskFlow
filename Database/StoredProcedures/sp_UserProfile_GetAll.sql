-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_UserProfile_GetAll
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        u.Id AS UserId,
        u.Email,
        ISNULL(p.FullName, N'') AS FullName,
        p.Department,
        p.JobTitle,
        ISNULL(p.IsActive, 1) AS IsActive,
        p.CreatedAtUtc,
        p.UpdatedAtUtc,
        ISNULL(STRING_AGG(r.Name, N', '), N'') AS Roles
    FROM dbo.AspNetUsers u
    LEFT JOIN dbo.UserProfiles p ON p.UserId = u.Id
    LEFT JOIN dbo.AspNetUserRoles ur ON ur.UserId = u.Id
    LEFT JOIN dbo.AspNetRoles r ON r.Id = ur.RoleId
    GROUP BY u.Id, u.Email, p.FullName, p.Department, p.JobTitle, p.IsActive, p.CreatedAtUtc, p.UpdatedAtUtc
    ORDER BY ISNULL(p.FullName, u.Email);
END
GO
