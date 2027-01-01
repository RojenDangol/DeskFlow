using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Domain.Enums;
using DeskFlow.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;

namespace DeskFlow.Web.Controllers;

[AllowAnonymous]
public sealed class KnowledgeBaseController(IKnowledgeArticleService articleService, ICategoryService categoryService) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(string? search, int? categoryId, CancellationToken cancellationToken)
    {
        var articles = await articleService.GetPublishedAsync(search, categoryId, cancellationToken);
        var categories = await categoryService.GetAllAsync(cancellationToken);

        return View(new KnowledgeBaseIndexViewModel
        {
            Search = search,
            CategoryId = categoryId,
            Categories = BuildCategoryOptions(categories, categoryId, activeOnly: false),
            Articles = articles
        });
    }

    [HttpGet]
    public async Task<IActionResult> Article(int id, CancellationToken cancellationToken)
    {
        var article = await articleService.GetByIdAsync(id, cancellationToken);
        if (article is null || article.Status != KnowledgeArticleStatus.Published)
            return NotFound();

        return View(article);
    }

    private static IReadOnlyList<SelectListItem> BuildCategoryOptions(IEnumerable<CategoryDto> categories, int? selectedId, bool activeOnly)
    {
        var items = new List<SelectListItem> { new("All categories", "") };
        foreach (var category in categories.Where(c => !activeOnly || c.IsActive).OrderBy(c => c.Name))
        {
            items.Add(new SelectListItem(category.Name, category.Id.ToString(), selectedId == category.Id));
        }

        return items;
    }
}
