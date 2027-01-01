using DeskFlow.Application.Interfaces;
using DeskFlow.Application.Services;
using DeskFlow.Infrastructure.Database;
using DeskFlow.Infrastructure.Data;
using DeskFlow.Infrastructure.Repositories;
using DeskFlow.Infrastructure.Storage;
using DeskFlow.Web.BackgroundServices;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;

var builder = WebApplication.CreateBuilder(args);

// Add services to the container.
var connectionString = builder.Configuration.GetConnectionString("DefaultConnection")
    ?? throw new InvalidOperationException("Connection string 'DefaultConnection' not found.");

builder.Services.AddDbContext<ApplicationDbContext>(options =>
    options.UseSqlServer(connectionString));
builder.Services.AddDatabaseDeveloperPageExceptionFilter();

builder.Services.AddDefaultIdentity<ApplicationUser>(options => options.SignIn.RequireConfirmedAccount = true)
    .AddRoles<IdentityRole>()
    .AddEntityFrameworkStores<ApplicationDbContext>();

// Database layer: stored-procedure implementations via Dapper.
builder.Services.AddSingleton<IDbConnectionFactory>(new SqlDbConnectionFactory(connectionString));
builder.Services.AddScoped<ICategoryRepository, CategoryRepository>();
builder.Services.AddScoped<ICategoryService, CategoryService>();
builder.Services.AddScoped<IUserProfileRepository, UserProfileRepository>();
builder.Services.AddScoped<IUserProfileService, UserProfileService>();
builder.Services.AddScoped<ISlaPolicyRepository, SlaPolicyRepository>();
builder.Services.AddScoped<ISlaPolicyService, SlaPolicyService>();
builder.Services.AddScoped<ITicketRepository, TicketRepository>();
builder.Services.AddScoped<ITicketService, TicketService>();
builder.Services.AddScoped<ITicketCommentRepository, TicketCommentRepository>();
builder.Services.AddScoped<ITicketCommentService, TicketCommentService>();
builder.Services.AddScoped<ITicketAttachmentRepository, TicketAttachmentRepository>();
builder.Services.AddScoped<ITicketAttachmentService, TicketAttachmentService>();
builder.Services.AddScoped<ISlaDashboardRepository, SlaDashboardRepository>();
builder.Services.AddScoped<ISlaDashboardService, SlaDashboardService>();
builder.Services.AddScoped<INotificationRepository, NotificationRepository>();
builder.Services.AddScoped<INotificationService, NotificationService>();
builder.Services.AddScoped<IBusinessHoursRepository, BusinessHoursRepository>();
builder.Services.AddScoped<IBusinessHoursService, BusinessHoursService>();
builder.Services.AddScoped<IEmailRepository, EmailRepository>();
builder.Services.AddScoped<IEmailService, EmailService>();
builder.Services.AddScoped<ITicketAuditRepository, TicketAuditRepository>();
builder.Services.AddScoped<ITicketAuditService, TicketAuditService>();
builder.Services.AddScoped<ICannedResponseRepository, CannedResponseRepository>();
builder.Services.AddScoped<ICannedResponseService, CannedResponseService>();
builder.Services.AddScoped<IKnowledgeArticleRepository, KnowledgeArticleRepository>();
builder.Services.AddScoped<IKnowledgeArticleService, KnowledgeArticleService>();
builder.Services.AddScoped<IReportRepository, ReportRepository>();
builder.Services.AddScoped<IReportService, ReportService>();
builder.Services.AddScoped<IAssignmentRuleRepository, AssignmentRuleRepository>();
builder.Services.AddScoped<IAssignmentRuleService, AssignmentRuleService>();
builder.Services.AddScoped<IEscalationRuleRepository, EscalationRuleRepository>();
builder.Services.AddScoped<IEscalationRuleService, EscalationRuleService>();
builder.Services.AddScoped<ITicketSatisfactionRepository, TicketSatisfactionRepository>();
builder.Services.AddScoped<ITicketSatisfactionService, TicketSatisfactionService>();
builder.Services.AddScoped<ITicketLinkRepository, TicketLinkRepository>();
builder.Services.AddScoped<ITicketLinkService, TicketLinkService>();

// Periodically writes SLA at-risk / breach notifications (idempotent; safe to run on every start).
builder.Services.AddHostedService<SlaAlertWorker>();
// Periodically sends queued outbound emails via the configured SMTP server.
builder.Services.AddHostedService<EmailDispatchWorker>();

// Uploaded files are kept outside wwwroot and served only through authenticated controller actions.
var attachmentRoot = builder.Configuration["AttachmentStorage:RootPath"] ?? "App_Data/attachments";
if (!Path.IsPathRooted(attachmentRoot))
    attachmentRoot = Path.Combine(builder.Environment.ContentRootPath, attachmentRoot);
builder.Services.AddSingleton<IAttachmentStorage>(new LocalAttachmentStorage(attachmentRoot));

builder.Services.AddControllersWithViews();

var app = builder.Build();

// Configure the HTTP request pipeline.
if (app.Environment.IsDevelopment())
{
    app.UseMigrationsEndPoint();
}
else
{
    app.UseExceptionHandler("/Home/Error");
    // The default HSTS value is 30 days. You may want to change this for production scenarios, see https://aka.ms/aspnetcore-hsts.
    app.UseHsts();
}

app.UseHttpsRedirection();
app.UseRouting();

app.UseAuthorization();

app.MapStaticAssets();

app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Home}/{action=Index}/{id?}")
    .WithStaticAssets();

app.MapRazorPages()
   .WithStaticAssets();

app.Run();