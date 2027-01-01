using System.ComponentModel.DataAnnotations;

namespace DeskFlow.Web.Models;

public sealed class CannedResponseViewModel
{
    public int Id { get; set; }

    [Required, StringLength(120)]
    public string Title { get; set; } = string.Empty;

    [Required, StringLength(10000)]
    [Display(Name = "Template body")]
    public string Body { get; set; } = string.Empty;

    [Display(Name = "Active (available to insert in ticket replies)")]
    public bool IsActive { get; set; } = true;
}
