using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DeskFlow.Web.Controllers;

[Authorize(Roles = "Administrator")]
public sealed class EmailSettingsController(IEmailService emailService) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(CancellationToken cancellationToken)
    {
        var settings = await emailService.GetSettingsAsync(cancellationToken);
        return View(MapToViewModel(settings, User.Identity?.Name));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Index(EmailSettingsViewModel model, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid)
            return View(model);

        try
        {
            await emailService.SaveSettingsAsync(
                new SaveEmailSettingsRequest(
                    model.SmtpHost,
                    model.SmtpPort,
                    model.SmtpUsername,
                    model.SmtpPassword,
                    model.EnableSsl,
                    model.SenderEmail,
                    model.SenderName,
                    model.IsEnabled),
                cancellationToken);

            TempData["Success"] = model.IsEnabled
                ? "SMTP settings saved. Outbound email notifications are enabled."
                : "SMTP settings saved. Outbound email notifications are paused.";
            return RedirectToAction(nameof(Index));
        }
        catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            return View(model);
        }
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> SendTest(string? testRecipient, CancellationToken cancellationToken)
    {
        try
        {
            await emailService.SendTestEmailAsync(testRecipient ?? string.Empty, cancellationToken);
            TempData["Success"] = $"Test email sent to {testRecipient?.Trim()}.";
        }
        catch (Exception ex) when (ex is ArgumentException or InvalidOperationException or System.Net.Mail.SmtpException)
        {
            TempData["Error"] = $"Could not send test email: {ex.Message}";
        }

        return RedirectToAction(nameof(Index));
    }

    private static EmailSettingsViewModel MapToViewModel(EmailSettingsDto settings, string? defaultRecipient) => new()
    {
        SmtpHost = settings.SmtpHost,
        SmtpPort = settings.SmtpPort <= 0 ? 587 : settings.SmtpPort,
        SmtpUsername = settings.SmtpUsername,
        SmtpPassword = settings.SmtpPassword,
        EnableSsl = settings.EnableSsl,
        SenderEmail = settings.SenderEmail,
        SenderName = string.IsNullOrWhiteSpace(settings.SenderName) ? "DeskFlow Helpdesk" : settings.SenderName,
        IsEnabled = settings.IsEnabled,
        UpdatedAtUtc = settings.UpdatedAtUtc,
        TestRecipient = defaultRecipient
    };
}
