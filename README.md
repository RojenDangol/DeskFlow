# DeskFlow — Helpdesk & SLA Management System

An enterprise-grade IT service management and support ticketing platform built with **.NET 10**, **ASP.NET Core MVC**, and **SQL Server**. Designed around **Clean Architecture** principles with a strict **stored-procedure-only** data access layer.

---

## Architecture & Design Decisions

DeskFlow follows a modular **Clean Architecture** structure that enforces inward dependency rules and keeps business logic completely decoupled from UI and database mechanics:

```text
DeskFlow.sln
├── src/
│   ├── DeskFlow.Domain/          # Core domain entities, enums, and domain rules (zero dependencies)
│   ├── DeskFlow.Application/     # Use cases, DTOs, service interfaces, business validation, managers
│   ├── DeskFlow.Infrastructure/  # Stored-procedure repositories (Dapper), SQL scripts, EF Core Identity
│   └── DeskFlow.Web/             # ASP.NET Core MVC presentation layer (Controllers, Views, Endpoints, DI)
└── tests/
    ├── DeskFlow.UnitTests/       # Domain and application service unit tests (xUnit)
    └── DeskFlow.IntegrationTests/# End-to-end integration tests
```

### Key Architectural Highlights
* **Stored-Procedure-Only Data Layer:** Zero inline SQL queries exist in the C# codebase. All application queries, mutations, and seed operations reside in versioned `.sql` scripts and stored procedures under `DeskFlow.Infrastructure/Database/Scripts/` and are invoked strictly by procedure name via **Dapper**.
* **Hybrid Persistence Strategy:** Application data (`Categories`, `SLA Policies`, `Tickets`, `Audit Logs`) is managed through explicit T-SQL scripts and stored procedures, while **ASP.NET Core Identity** handles authentication, password hashing, and role-based claims.
* **Role-Based Access Control (RBAC):** Pre-configured roles (`Administrator`, `Agent`, `Customer`) restrict administrative workflows (such as category and SLA policy management) at both the controller and navigation layers.

---

## Tech Stack

* **Framework:** .NET 10 / ASP.NET Core MVC
* **Database:** Microsoft SQL Server (2022 Express / Developer)
* **Data Access:** Dapper (`CommandType.StoredProcedure`) + Entity Framework Core (Identity schema)
* **Authentication:** ASP.NET Core Identity with Role Claims
* **Testing:** xUnit

---

## Getting Started

### Prerequisites
* [.NET 10 SDK](https://microsoft.com)
* [SQL Server](https://microsoft.com) & [SQL Server Management Studio (SSMS)](https://microsoft.com)
* EF Core CLI tools (`dotnet tool install --global dotnet-ef`)

### 1. Configure Database Connection
For security, database credentials are kept out of `appsettings.json` and managed via **.NET User Secrets** in development.

Initialize and set your local SQL Server connection string from the solution root:

```powershell
dotnet user-secrets set "ConnectionStrings:DefaultConnection" "Server=<YOUR_SERVER_INSTANCE>;Database=DeskFlowDb;User Id=<YOUR_USER>;Password=<YOUR_PASSWORD>;TrustServerCertificate=True;MultipleActiveResultSets=true" --project src/DeskFlow.Web
```
*(Alternatively, update `DefaultConnection` in `src/DeskFlow.Web/appsettings.json` if using Windows Authentication).*

### 2. Apply Identity Schema & Run Database Scripts
First, apply the Entity Framework Core migration to initialize the Identity tables (`AspNetUsers`, `AspNetRoles`, etc.):

```powershell
dotnet ef database update --project src/DeskFlow.Infrastructure --startup-project src/DeskFlow.Web
```

Next, execute the T-SQL scripts in order using **SSMS** or `sqlcmd` to create application tables, stored procedures, and seed data:

```powershell
sqlcmd -S "<YOUR_SERVER_INSTANCE>" -U "<YOUR_USER>" -P "<YOUR_PASSWORD>" -d "DeskFlowDb" -b -C -i "src/DeskFlow.Infrastructure/Database/Scripts/001_CreateTables.sql"
sqlcmd -S "<YOUR_SERVER_INSTANCE>" -U "<YOUR_USER>" -P "<YOUR_PASSWORD>" -d "DeskFlowDb" -b -C -i "src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql"
sqlcmd -S "<YOUR_SERVER_INSTANCE>" -U "<YOUR_USER>" -P "<YOUR_PASSWORD>" -d "DeskFlowDb" -b -C -i "src/DeskFlow.Infrastructure/Database/Scripts/003_SeedData.sql"
```

This seeds:
* **Identity Roles:** `Administrator`, `Agent`, `Customer`
* **Default Categories:** `Hardware`, `Software`, `Network`

### 3. Run the Application
```powershell
dotnet run --project src/DeskFlow.Web
```

### 4. Grant Administrator Access
1. Register a new account through the web UI (`/Identity/Account/Register`).
2. Assign the `Administrator` role in SSMS using the built-in stored procedure:
   ```sql
   USE DeskFlowDb;
   GO
   EXEC dbo.sp_Identity_AssignRoleByEmail
       @Email = N'your-registered-email@example.com',
       @RoleName = N'Administrator';
   GO
   ```
3. Log out and log back in to refresh your role claims and access `/Categories`.

---

## Project Roadmap

- [x] Clean Architecture solution structure & dependency rules
- [x] ASP.NET Core Identity with role-based authorization
- [x] Stored-procedure database layer (`Dapper` + T-SQL scripts)
- [x] **Model 1:** Ticket Categories CRUD (`dbo.Categories` + stored procedures)
- [ ] **Model 0:** Extended User Profiles (`UserProfile` linked to Identity)
- [ ] **Model 2:** SLA Policies & Priority Deadlines (`SlaPolicy`)
- [ ] **Model 3:** Core Ticket Workflow & Concurrency Control (`Ticket`)
- [ ] **Model 4 & 5:** Public/Internal Comments & Immutable Audit Timeline
- [ ] **Background Jobs:** Automated SLA breach detection & escalation alerts
