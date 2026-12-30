-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_UserProfile_GetByUserId
    @UserId NVARCHAR(450)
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
        (SELECT ISNULL(STRING_AGG(r.Name, N', '), N'')
         FROM dbo.AspNetUserRoles ur
         INNER JOIN dbo.AspNetRoles r ON r.Id = ur.RoleId
         WHERE ur.UserId = u.Id) AS Roles
    FROM dbo.AspNetUsers u
    LEFT JOIN dbo.UserProfiles p ON p.UserId = u.Id
    WHERE u.Id = @UserId;
END
GO
