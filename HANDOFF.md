> Purpose: minimal context for the next model/session to continue DeskFlow without re-scanning the whole repo.
> Last updated: 2027-01-01. Current worktree is **dirty** (uncommitted changes).

## 1) Project snapshot
- **Product:** DeskFlow Helpdesk & SLA Management System (portfolio project).
- **Stack:** .NET 10, ASP.NET Core MVC, SQL Server, Dapper (`CommandType.StoredProcedure` only), ASP.NET Core Identity (EF Core for Identity schema only), Bootstrap/jQuery UI.
- **Solution:** `DeskFlow.sln`
  - `src/DeskFlow.Domain/` - entities/enums/domain rules (no deps)
  - `src/DeskFlow.Application/` - DTOs, service interfaces, business logic
  - `src/DeskFlow.Infrastructure/` - Dapper repositories, SQL scripts, Identity DbContext
  - `src/DeskFlow.Web/` - MVC controllers/views, DI (`Program.cs`), background services
  - `tests/DeskFlow.UnitTests/`, `tests/DeskFlow.IntegrationTests/`
- **DB:** `DeskFlowDb` on `URANUS-PC-13\SQLEXPRESS2022` (SQL auth/user-secrets in dev; see `src/DeskFlow.Web/appsettings.json` / user secrets key `ConnectionStrings:DefaultConnection`).
- **Repo root:** `C:\Users\rojen.dangol\Documents\Default Project` (git repo, default branch `master`).

## 2) Hard rules (do not violate)
- **No inline SQL in C#.** Every app DB call must use a stored procedure via Dapper with `CommandType.StoredProcedure`.
- Keep **root `Database/` catalog** in sync for every table/SP/migration (one object per file). Runnable scripts live in `src/DeskFlow.Infrastructure/Database/Scripts/`.
- SQL scripts under `src/DeskFlow.Infrastructure/Database/Scripts/` must remain **pure ASCII**.
- Use `sqlcmd -I` for ad-hoc SQL.
- Build **one model at a time**; after implementation/verification, wait for user to test and confirm before starting next.
- UI must match existing navbar/layout patterns and support light/dark mode.
- Prefer `C:\Users\rojen.dangol\AppData\Local\Temp\opencode` for temp files.
- **Keep this file updated:** after each completed feature/model (or any meaningful change), update `HANDOFF.md` (status, DB counts/objects, key files, migrations, gotchas, next step) so the next session can resume with minimal context.

## 3) What is already implemented
Completed models/features (in rough order): Clean Architecture + Identity/RBAC, Categories, User Profiles, SLA Policies, Core Ticket Workflow (create/assign/status), Comments (public/internal) + Attachments, SLA Dashboard, In-app Notifications, Business Hours, Email Notifications & Preferences, Audit Log / Activity Timeline, Canned Responses / Reply Templates, Knowledge Base / Help Articles, Reports & CSV Export, Auto-Assignment / Escalation Rules (confirmed working), **Customer satisfaction (CSAT)** (confirmed working).

### Email Notifications & Preferences (confirmed working)
- Outbox queue (`dbo.EmailQueue`) + `EmailDispatchWorker` (30s). Admin SMTP settings `/EmailSettings`; per-user opt-ins on `/MyProfile`. Queueing wrapped in try/catch; actors excluded from own actions. Migration 007 applied.

### Audit Log / Activity Timeline (migration applied by user, pending functional confirmation)
- Immutable `dbo.TicketAuditLogs` + `sp_TicketAudit_Create` / `sp_TicketAudit_GetByTicket(@TicketId,@IncludeInternal)`. Migration 008 applied by user.
- Logs: ticket created/assigned/status changed/comment/internal note added/comment/internal note deleted/attachment added/deleted. UI: `Views/Tickets/_AuditTimeline.cshtml`; internal-note events hidden from customers.

### Canned Responses / Reply Templates (migration applied by user, pending functional confirmation)
- `dbo.CannedResponses` + 6 SPs (`sp_CannedResponse_*`). Migration 009 applied by user.
- Staff/Admin manage templates at `/CannedResponses`; ticket reply picker inserts template with placeholders `{{RequesterName}}`, `{{TicketNumber}}`, `{{TicketSubject}}`, `{{AgentName}}`.

### Knowledge Base / Help Articles (migration applied, pending user confirmation)
- `dbo.KnowledgeArticles` + 6 SPs (`sp_KnowledgeArticle_*`). Migration 010 applied.
- Public `/KnowledgeBase` (published-only, search/category filter) and `/KnowledgeBase/Article/{id}`. Staff manage at `/KnowledgeBaseManage` (draft/published).

### Reports & CSV Export (migration applied, pending user confirmation)
- **DB (no new table):** SP `dbo.sp_Report_Tickets(@FromUtc,@ToUtc,@Status,@Priority,@CategoryId,@AssigneeId,@Search)`. Migration 011 applied.
- **UI:** `/Reports` (Admin/Agent) with filters (date/status/priority/category/assignee/search), summary cards, results table, and CSV export preserving filters.

### Auto-Assignment / Escalation Rules (confirmed working)
- Tables `dbo.AssignmentRules`, `dbo.EscalationRules`, `dbo.TicketEscalationLogs`; migration 012 applied. Admin UI `/AutomationRules`.
- Auto-assignment on ticket create via `sp_AssignmentRule_FindMatch` + existing assign flow. Escalations run in `SlaAlertWorker` via `sp_Escalation_Run` (deduped).

### Latest: Customer satisfaction (CSAT) (confirmed working)
- **Purpose:** requester rates support (1-5) with optional comment after ticket is Resolved/Closed; one feedback per ticket.
- **DB:** table `dbo.TicketSatisfactions` (unique per TicketId, FK to Tickets/Users, rating 1-5). Migration: `src/DeskFlow.Infrastructure/Database/Scripts/013_AddTicketSatisfaction.sql` (applied).
- **SPs (2):** `sp_TicketSatisfaction_GetByTicket`, `sp_TicketSatisfaction_Create` (validates ticket exists, requester owns ticket, status is Resolved/Closed, not already submitted; inserts feedback).
- **App/Infra:** `Application/DTOs/TicketSatisfactionDto.cs`, `Interfaces/ITicketSatisfactionRepository.cs|ITicketSatisfactionService.cs`, `Services/TicketSatisfactionService.cs`, `Infrastructure/Repositories/TicketSatisfactionRepository.cs` (Dapper/SP only). DI in `Web/Program.cs`.
- **Web UI:** ticket details loads satisfaction (`TicketSatisfactionService.GetByTicketAsync`) and shows `Views/Tickets/_Satisfaction.cshtml`. Requester sees submit form only when ticket is Resolved/Closed and no feedback exists; after submit (or for staff/others) shows saved rating/comment. POST action: `TicketsController.SubmitSatisfaction`.

## 4) DB catalog status
- `Database/README.md` documents **28 tables / 87 stored procedures** (includes migrations through `013_AddTicketSatisfaction`).
- Root catalog updated for `TicketSatisfactions` and the 2 CSAT SPs.

## 5) Build / run / quick checks
```powershell
dotnet build src/DeskFlow.Web/DeskFlow.Web.csproj
dotnet run --project src/DeskFlow.Web/DeskFlow.Web.csproj   # http://localhost:5239
```
Ad-hoc SQL checks:
```powershell
sqlcmd -S "URANUS-PC-13\SQLEXPRESS2022" -d DeskFlowDb -U sa -P "P@ssw0rD" -C -I -Q "SELECT TOP 10 * FROM dbo.TicketSatisfactions ORDER BY Id DESC;"
```

## 6) Known gotchas
- `rpswa.dswa.cache.json` lock/build issues can happen if `dotnet build` runs while the web app is running. (This session: running app locked DLLs; web build passed with `-p:OutDir=bin\BuildCheck\`.)
- Email sending is disabled until an Admin enables it in `/EmailSettings`.
- Background dispatch is in-process (`EmailDispatchWorker`); app must be running to drain `EmailQueue`. Escalation rules run inside `SlaAlertWorker`.
- Migrations 008-013 are applied. Functional confirmation still pending for Audit Log, Canned Responses, Knowledge Base, and Reports. Auto-Assignment/Escalation and CSAT confirmed working.
- `sqlcmd -E` (Windows auth) failed in this shell for `DeskFlowDb`; SQL auth (`sa`) worked when provided.
- Audit events are logged going forward; existing tickets will not have historical backfilled events.
- `Database/README.md` migration entries point to `src/DeskFlow.Infrastructure/Database/Scripts/...` (not duplicated into `Database/Migrations/`).
- Escalation actions are deduped by `TicketEscalationLogs` unique key (ticket+rule+trigger+target) to avoid repeated reassignment/priority churn on every worker tick.
- CSAT: one submission per ticket (DB unique index + SP check); only the ticket requester can submit; only when ticket is Resolved/Closed.

## 7) Current state / next step
- **Status:** CSAT confirmed working by user (migration 013 applied).
- **Next:** User to pick next model (one at a time). Confirm scope before implementation; consider committing current dirty work first.
- **Good next candidates:** Ticket merge/linking, Dashboard/report polish (include CSAT in reports), SLA pause/on-hold business-hours handling.
- **Before starting next model:** confirm with user; consider committing current dirty work. Follow one-model-at-a-time rule and update `Database/` catalog + README counts for any new DB objects.
- **Maintenance:** update this `HANDOFF.md` after each feature/model is completed (or whenever project state changes) so it stays the single source of resume context.
