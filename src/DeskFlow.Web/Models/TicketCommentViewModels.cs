using System.ComponentModel.DataAnnotations;

namespace DeskFlow.Web.Models;

public sealed class AddTicketCommentViewModel
{
    public int TicketId { get; set; }

    [Required(ErrorMessage = "Comment cannot be empty.")]
    [StringLength(10000, ErrorMessage = "Comment cannot exceed 10000 characters.")]
    public string Body { get; set; } = string.Empty;

    public bool IsInternal { get; set; }
}
