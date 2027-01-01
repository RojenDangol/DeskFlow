using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Domain.Enums;
using DeskFlow.Infrastructure.Data;
using DeskFlow.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;

namespace DeskFlow.Web.Controllers;

[Authorize(Roles = "Administrator,Agent")]
public sealed class KnowledgeBaseManageController(
    IKnowledgeArticleService articleService,
    ICategoryService categoryService,
    UserManager<ApplicationUser> userManager) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(string? search, int? categoryId, KnowledgeArticleStatus? status, CancellationToken cancellationToken)
    {
        var articles = await articleService.GetManageAsync(search, categoryId, status, cancellationToken);
        var categories = await categoryService.GetAllAsync(cancellationToken);

        return View(new KnowledgeBaseManageViewModel
        {
            Search = search,
            CategoryId = categoryId,
            Status = status,
            Categories = BuildCategoryOptions(categories, categoryId),
            Statuses = BuildStatusOptions(status),
            Articles = articles
        });
    }

    [HttpGet]
    public async Task<IActionResult> Create(CancellationToken cancellationToken)
    {
        var categories = await categoryService.GetAllAsync(cancellationToken);
        return View(new KnowledgeArticleEditViewModel
        {
            Categories = BuildCategoryOptions(categories, null)
        });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(KnowledgeArticleEditViewModel model, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid)
        {
            model.Categories = BuildCategoryOptions(await categoryService.GetAllAsync(cancellationToken), model.CategoryId);
            return View(model);
        }

        try
        {
            await articleService.CreateAsync(
                new CreateKnowledgeArticleRequest(model.Title, model.Summary, model.Body, model.CategoryId, model.Status, userManager.GetUserId(User)),
                cancellationToken);
            TempData["Success"] = model.Status == KnowledgeArticleStatus.Published ? "Article published." : "Draft saved.";
            return RedirectToAction(nameof(Index));
        }
        catch (ArgumentException ex)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            model.Categories = BuildCategoryOptions(await categoryService.GetAllAsync(cancellationToken), model.CategoryId);
            return View(model);
        }
    }

    [HttpGet]
    public async Task<IActionResult> Edit(int id, CancellationToken cancellationToken)
    {
        var article = await articleService.GetByIdAsync(id, cancellationToken);
        if (article is null)
            return NotFound();

        var categories = await categoryService.GetAllAsync(cancellationToken);
        return View(new KnowledgeArticleEditViewModel
        {
            Id = article.Id,
            Title = article.Title,
            Summary = article.Summary,
            Body = article.Body,
            CategoryId = article.CategoryId,
            Status = article.Status,
            Categories = BuildCategoryOptions(categories, article.CategoryId)
        });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(KnowledgeArticleEditViewModel model, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid)
        {
            model.Categories = BuildCategoryOptions(await categoryService.GetAllAsync(cancellationToken), model.CategoryId);
            return View(model);
        }

        try
        {
            var updated = await articleService.UpdateAsync(
                new UpdateKnowledgeArticleRequest(model.Id, model.Title, model.Summary, model.Body, model.CategoryId, model.Status),
                cancellationToken);
            if (!updated)
                return NotFound();

            TempData["Success"] = "Article updated.";
            return RedirectToAction(nameof(Index));
        }
        catch (ArgumentException ex)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            model.Categories = BuildCategoryOptions(await categoryService.GetAllAsync(cancellationToken), model.CategoryId);
            return View(model);
        }
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Delete(int id, CancellationToken cancellationToken)
    {
        var deleted = await articleService.DeleteAsync(id, cancellationToken);
        if (!deleted)
            return NotFound();

        TempData["Success"] = "Article deleted.";
        return RedirectToAction(nameof(Index));
    }

    private static IReadOnlyList<SelectListItem> BuildCategoryOptions(IEnumerable<CategoryDto> categories, int? selectedId)
    {
        var items = new List<SelectListItem> { new("No category", "") };
        foreach (var category in categories.OrderBy(c => c.Name))
        {
            var label = category.IsActive ? category.Name : $"{category.Name} (inactive)";
            items.Add(new SelectListItem(label, category.Id.ToString(), selectedId == category.Id));
        }
        return items;
    }

    private static IReadOnlyList<SelectListItem> BuildStatusOptions(KnowledgeArticleStatus? selected)
    {
        return new List<SelectListItem>
        {
            new("All statuses", "", selected is null),
            new("Draft", ((byte)KnowledgeArticleStatus.Draft).ToString(), selected == KnowledgeArticleStatus.Draft),
            new("Published", ((byte)KnowledgeArticleStatus.Published).ToString(), selected == KnowledgeArticleStatus.Published)
        };
    }
}
