using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Domain.Enums;

namespace DeskFlow.Application.Services;

public sealed class KnowledgeArticleService(IKnowledgeArticleRepository repository) : IKnowledgeArticleService
{
    public Task<IReadOnlyList<KnowledgeArticleDto>> GetPublishedAsync(string? search, int? categoryId, CancellationToken cancellationToken = default)
        => repository.GetPublishedAsync(Normalize(search), categoryId > 0 ? categoryId : null, cancellationToken);

    public Task<IReadOnlyList<KnowledgeArticleDto>> GetManageAsync(string? search, int? categoryId, KnowledgeArticleStatus? status, CancellationToken cancellationToken = default)
        => repository.GetManageAsync(Normalize(search), categoryId > 0 ? categoryId : null, status, cancellationToken);

    public Task<KnowledgeArticleDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default)
        => repository.GetByIdAsync(id, cancellationToken);

    public async Task<int> CreateAsync(CreateKnowledgeArticleRequest request, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(request);
        Validate(request.Title, request.Summary, request.Body, request.Status);
        return await repository.CreateAsync(request with
        {
            Title = request.Title.Trim(),
            Summary = Normalize(request.Summary),
            Body = request.Body.Trim(),
            CategoryId = request.CategoryId > 0 ? request.CategoryId : null
        }, cancellationToken);
    }

    public async Task<bool> UpdateAsync(UpdateKnowledgeArticleRequest request, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(request);
        ArgumentOutOfRangeException.ThrowIfNegativeOrZero(request.Id);
        Validate(request.Title, request.Summary, request.Body, request.Status);
        return await repository.UpdateAsync(request with
        {
            Title = request.Title.Trim(),
            Summary = Normalize(request.Summary),
            Body = request.Body.Trim(),
            CategoryId = request.CategoryId > 0 ? request.CategoryId : null
        }, cancellationToken);
    }

    public Task<bool> DeleteAsync(int id, CancellationToken cancellationToken = default)
    {
        ArgumentOutOfRangeException.ThrowIfNegativeOrZero(id);
        return repository.DeleteAsync(id, cancellationToken);
    }

    private static void Validate(string title, string? summary, string body, KnowledgeArticleStatus status)
    {
        if (string.IsNullOrWhiteSpace(title))
            throw new ArgumentException("Title is required.", nameof(title));
        if (title.Trim().Length > 200)
            throw new ArgumentException("Title cannot exceed 200 characters.", nameof(title));
        if (!string.IsNullOrWhiteSpace(summary) && summary.Trim().Length > 500)
            throw new ArgumentException("Summary cannot exceed 500 characters.", nameof(summary));
        if (string.IsNullOrWhiteSpace(body))
            throw new ArgumentException("Article body is required.", nameof(body));
        if (!Enum.IsDefined(status))
            throw new ArgumentException("Invalid article status.", nameof(status));
    }

    private static string? Normalize(string? value)
    {
        if (string.IsNullOrWhiteSpace(value))
            return null;
        return value.Trim();
    }
}
