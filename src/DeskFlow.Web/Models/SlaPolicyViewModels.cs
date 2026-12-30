using System.ComponentModel.DataAnnotations;
using DeskFlow.Domain.Enums;

namespace DeskFlow.Web.Models;

public sealed class SlaPolicyFormViewModel
{
    public int Id { get; set; }

    [Required, StringLength(100)]
    public string Name { get; set; } = string.Empty;

    [Display(Name = "Priority")]
    public TicketPriority Priority { get; set; } = TicketPriority.Medium;

    [Range(1, 43200, ErrorMessage = "First response target must be between 1 and 43200 minutes.")]
    [Display(Name = "First Response Target (minutes)")]
    public int FirstResponseMinutes { get; set; } = 60;

    [Range(1, 525600, ErrorMessage = "Resolution target must be between 1 and 525600 minutes.")]
    [Display(Name = "Resolution Target (minutes)")]
    public int ResolutionMinutes { get; set; } = 480;

    [Display(Name = "Active")]
    public bool IsActive { get; set; } = true;
}
