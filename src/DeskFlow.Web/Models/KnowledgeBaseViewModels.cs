using System.ComponentModel.DataAnnotations;
using DeskFlow.Application.DTOs;
using DeskFlow.Domain.Enums;
using Microsoft.AspNetCore.Mvc.Rendering;

namespace DeskFlow.Web.Models;

public sealed class KnowledgeBaseIndexViewModel
{
    public string? Search { get; set; }
    public int? CategoryId { get; set; }
    public IReadOnlyList<SelectListItem> Categories { get; set; } = Array.Empty<SelectListItem>();
    public IReadOnlyList<KnowledgeArticleDto> Articles { get; set; } = Array.Empty<KnowledgeArticleDto>();
}

public sealed class KnowledgeBaseManageViewModel
{
    public string? Search { get; set; }
    public int? CategoryId { get; set; }
    public KnowledgeArticleStatus? Status { get; set; }
    public IReadOnlyList<SelectListItem> Categories { get; set; } = Array.Empty<SelectListItem>();
    public IReadOnlyList<SelectListItem> Statuses { get; set; } = Array.Empty<SelectListItem>();
    public IReadOnlyList<KnowledgeArticleDto> Articles { get; set; } = Array.Empty<KnowledgeArticleDto>();
}

public sealed class KnowledgeArticleEditViewModel
{
    public int Id { get; set; }

    [Required, StringLength(200)]
    public string Title { get; set; } = string.Empty;

    [StringLength(500)]
    [Display(Name = "Summary (optional)")]
    public string? Summary { get; set; }

    [Required]
    [Display(Name = "Article body")]
    public string Body { get; set; } = string.Empty;

    [Display(Name = "Category")]
    public int? CategoryId { get; set; }

    [Display(Name = "Status")]
    public KnowledgeArticleStatus Status { get; set; } = KnowledgeArticleStatus.Draft;

    public IReadOnlyList<SelectListItem> Categories { get; set; } = Array.Empty<SelectListItem>();
}
