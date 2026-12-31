USE [DeskFlowDb];
GO

EXEC dbo.sp_Identity_SeedRoles;
GO

EXEC dbo.sp_Category_Seed;
GO

EXEC dbo.sp_SlaPolicy_Seed;
GO

EXEC dbo.sp_BusinessHours_Seed;
GO
