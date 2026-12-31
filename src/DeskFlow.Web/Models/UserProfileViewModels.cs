using System.ComponentModel.DataAnnotations;

namespace DeskFlow.Web.Models;

public sealed class EditUserProfileViewModel
{
    public string UserId { get; set; } = string.Empty;

    public string? Email { get; set; }

    public string? Roles { get; set; }

    [Required, StringLength(200)]
    [Display(Name = "Full Name")]
    public string FullName { get; set; } = string.Empty;

    [StringLength(100)]
    public string? Department { get; set; }

    [StringLength(100)]
    [Display(Name = "Job Title")]
    public string? JobTitle { get; set; }

    [Display(Name = "Active")]
    public bool IsActive { get; set; } = true;
}

public sealed class MyProfileViewModel
{
    public string? Email { get; set; }

    [Required, StringLength(200)]
    [Display(Name = "Full Name")]
    public string FullName { get; set; } = string.Empty;

    [StringLength(100)]
    public string? Department { get; set; }

    [StringLength(100)]
    [Display(Name = "Job Title")]
    public string? JobTitle { get; set; }

    [Display(Name = "New tickets")]
    public bool EmailOnTicketCreated { get; set; } = true;

    [Display(Name = "Ticket assigned to me")]
    public bool EmailOnTicketAssigned { get; set; } = true;

    [Display(Name = "Status changes")]
    public bool EmailOnStatusChanged { get; set; } = true;

    [Display(Name = "New comments and replies")]
    public bool EmailOnCommentAdded { get; set; } = true;

    [Display(Name = "SLA alerts")]
    public bool EmailOnSlaAlert { get; set; } = true;
}
