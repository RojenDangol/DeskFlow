using System.ComponentModel.DataAnnotations;
using DeskFlow.Application.DTOs;
using Microsoft.AspNetCore.Mvc.Rendering;

namespace DeskFlow.Web.Models;

public sealed class ReportsIndexViewModel
{
    [DataType(DataType.Date)]
    public DateTime? From { get; set; }

    [DataType(DataType.Date)]
    public DateTime? To { get; set; }

    public int? Status { get; set; }
    public int? Priority { get; set; }
    public int? CategoryId { get; set; }
    public string? AssigneeId { get; set; }
    public string? Search { get; set; }

    public IReadOnlyList<SelectListItem> Statuses { get; set; } = Array.Empty<SelectListItem>();
    public IReadOnlyList<SelectListItem> Priorities { get; set; } = Array.Empty<SelectListItem>();
    public IReadOnlyList<SelectListItem> Categories { get; set; } = Array.Empty<SelectListItem>();
    public IReadOnlyList<SelectListItem> Assignees { get; set; } = Array.Empty<SelectListItem>();

    public IReadOnlyList<TicketReportRowDto> Rows { get; set; } = Array.Empty<TicketReportRowDto>();
    public int Total => Rows.Count;
    public int Resolved => Rows.Count(r => r.ResolvedAtUtc.HasValue);
    public int Open => Rows.Count(r => !r.ResolvedAtUtc.HasValue);
    public int FirstResponseBreached => Rows.Count(r => r.FirstResponseBreached);
    public int ResolutionBreached => Rows.Count(r => r.ResolutionBreached);

    public int CsatCount => Rows.Count(r => r.CsatRating.HasValue);
    public double CsatAverage => CsatCount > 0 ? Rows.Where(r => r.CsatRating.HasValue).Average(r => r.CsatRating!.Value) : 0;
}
