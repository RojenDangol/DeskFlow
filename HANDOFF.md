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
Completed models/features (in rough order): Clean Architecture + Identity/RBAC, Categories, User Profiles, SLA Policies, Core Ticket Workflow (create/assign/status), Comments (public/internal) + Attachments, SLA Dashboard, In-app Notifications, Business Hours, Email Notifications & Preferences, Audit Log / Activity Timeline, Canned Responses / Reply Templates, Knowledge Base / Help Articles, Auto-Assignment / Escalation Rules (confirmed working), Customer Satisfaction (CSAT) (confirmed working), Ticket Merge / Linking (confirmed working), Dashboard / Report Polish (confirmed working), **SLA Pause / On-Hold Handling** (latest, code complete; migration 015 applied, pending functional confirmation).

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

### Auto-Assignment / Escalation Rules (confirmed working)
- Tables `dbo.AssignmentRules`, `dbo.EscalationRules`, `dbo.TicketEscalationLogs`; migration 012 applied. Admin UI `/AutomationRules`.
- Auto-assignment on ticket create via `sp_AssignmentRule_FindMatch` + existing assign flow. Escalations run in `SlaAlertWorker` via `sp_Escalation_Run` (deduped).

### Customer Satisfaction (CSAT) (confirmed working)
- Table `dbo.TicketSatisfactions`; migration 013 applied. Requester CSAT rating (1-5) & comment after resolution/closure.

### Ticket Merge / Linking (confirmed working)
- Table `dbo.TicketLinks`; migration 014 applied. Linking related and duplicate tickets with audit events on both sides.

### Dashboard / Report Polish (confirmed working)
- Reports updated with CSAT metrics, KPI card, star ratings, and CSV export columns.

### Latest: SLA Pause / On-Hold Handling (confirmed working)
- **Purpose:** automatically pause SLA response and resolution clocks while tickets are in **Pending** (Waiting for Customer / On-Hold) status and resume them when moving back to Open or In Progress.
- **DB:** added `TotalPausedMinutes` (INT) and `PendingStartedAtUtc` (DATETIME2) columns to `dbo.Tickets`. Migration: `src/DeskFlow.Infrastructure/Database/Scripts/015_AddSlaPauseOnHold.sql` (applied).
- **SPs updated:** `sp_Ticket_ChangeStatus` (tracks when status becomes Pending, calculates paused minutes upon leaving Pending, and shifts `FirstResponseDueAtUtc` and `ResolutionDueAtUtc` forward by the paused duration, logging pause/resume details to `TicketAuditLogs`). `sp_Ticket_GetAll` and `sp_Ticket_GetById` updated to load pause columns into `TicketDto`.
- **App & UI:** `TicketDto` updated; ticket status change workflow automatically pauses/resumes SLAs and records audit trail.

## 4) DB catalog status
- `Database/README.md` documents **29 tables / 90 stored procedures** (includes migrations through `015_AddSlaPauseOnHold`).
- Root catalog updated for `Tickets.sql` and updated SPs (`sp_Ticket_GetAll`, `sp_Ticket_GetById`, `sp_Ticket_ChangeStatus`).

## 5) Build / run / quick checks
```powershell
dotnet build src/DeskFlow.Web/DeskFlow.Web.csproj
dotnet run --project src/DeskFlow.Web/DeskFlow.Web.csproj   # http://localhost:5239
```
Ad-hoc SQL checks:
```powershell
sqlcmd -S "URANUS-PC-13\SQLEXPRESS2022" -d DeskFlowDb -U sa -P "P@ssw0rD" -C -I -Q "SELECT TOP 10 Id, TicketNumber, Status, TotalPausedMinutes, PendingStartedAtUtc, FirstResponseDueAtUtc, ResolutionDueAtUtc FROM dbo.Tickets ORDER BY Id DESC;"
```

## 6) Known gotchas
- `rpswa.dswa.cache.json` lock/build issues can happen if `dotnet build` runs while the web app is running. (This session: running app locked DLLs; web build passed with `-p:OutDir=bin\BuildCheck\`.)
- Email sending is disabled until an Admin enables it in `/EmailSettings`.
- Background dispatch is in-process (`EmailDispatchWorker`); app must be running to drain `EmailQueue`. Escalation rules run inside `SlaAlertWorker`.
- Migrations 008-015 are applied. Functional confirmation still pending for Audit Log, Canned Responses, Knowledge Base, and Reports. Auto-Assignment, CSAT, Ticket Linking, Dashboard Polish, and SLA Pause confirmed working.
- `sqlcmd -E` (Windows auth) failed in this shell for `DeskFlowDb`; SQL auth (`sa`) worked when provided.
- Audit events are logged going forward; existing tickets will not have historical backfilled events.
- `Database/README.md` migration entries point to `src/DeskFlow.Infrastructure/Database/Scripts/...` (not duplicated into `Database/Migrations/`).

## 7) Current state / next step
- **Status:** SLA Pause / On-Hold Handling confirmed working by user (migration 015 applied).
- **Next:** User to pick next model (one at a time). Confirm scope before implementation; consider committing current dirty work first.
- **Good next candidates:** Custom ticket fields or Knowledge base article feedback (helpful voting).
- **Before starting next model:** confirm with user; consider committing current dirty work. Follow one-model-at-a-time rule and update `Database/` catalog + README counts for any new DB objects.
- **Maintenance:** update this `HANDOFF.md` after each feature/model is completed (or whenever project state changes) so it stays the single source of resume context.
