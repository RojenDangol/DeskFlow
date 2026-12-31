using System.ComponentModel.DataAnnotations;

namespace DeskFlow.Web.Models;

public sealed class EmailSettingsViewModel
{
    [Required(ErrorMessage = "SMTP host is required.")]
    [StringLength(200)]
    [Display(Name = "SMTP host")]
    public string SmtpHost { get; set; } = string.Empty;

    [Range(1, 65535, ErrorMessage = "Port must be between 1 and 65535.")]
    [Display(Name = "SMTP port")]
    public int SmtpPort { get; set; } = 587;

    [StringLength(200)]
    [Display(Name = "Username")]
    public string? SmtpUsername { get; set; }

    [DataType(DataType.Password)]
    [Display(Name = "Password")]
    public string? SmtpPassword { get; set; }

    [Display(Name = "Use SSL / TLS")]
    public bool EnableSsl { get; set; } = true;

    [Required(ErrorMessage = "Sender email is required.")]
    [EmailAddress(ErrorMessage = "Enter a valid sender email address.")]
    [StringLength(256)]
    [Display(Name = "Sender email")]
    public string SenderEmail { get; set; } = string.Empty;

    [Required(ErrorMessage = "Sender name is required.")]
    [StringLength(150)]
    [Display(Name = "Sender name")]
    public string SenderName { get; set; } = "DeskFlow Helpdesk";

    [Display(Name = "Enable outbound email notifications")]
    public bool IsEnabled { get; set; }

    public DateTime? UpdatedAtUtc { get; set; }

    public string? TestRecipient { get; set; }
}
