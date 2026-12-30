-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_Ticket_GetAssignableAgents
AS
BEGIN
    SET NOCOUNT ON;

    SELECT DISTINCT
        u.Id AS UserId,
        ISNULL(p.FullName, u.Email) AS DisplayName,
        u.Email
    FROM dbo.AspNetUsers u
    INNER JOIN dbo.AspNetUserRoles ur ON ur.UserId = u.Id
    INNER JOIN dbo.AspNetRoles r ON r.Id = ur.RoleId
    LEFT JOIN dbo.UserProfiles p ON p.UserId = u.Id
    WHERE r.NormalizedName IN (N'ADMINISTRATOR', N'AGENT')
    ORDER BY DisplayName;
END
GO
