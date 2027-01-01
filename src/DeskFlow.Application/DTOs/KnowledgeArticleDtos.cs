using DeskFlow.Domain.Enums;

namespace DeskFlow.Application.DTOs;

public sealed class KnowledgeArticleDto
{
    public int Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string? Summary { get; set; }
    public string Body { get; set; } = string.Empty;
    public int? CategoryId { get; set; }
    public string? CategoryName { get; set; }
    public KnowledgeArticleStatus Status { get; set; }
    public string? AuthorId { get; set; }
    public string? AuthorName { get; set; }
    public DateTime? PublishedAtUtc { get; set; }
    public DateTime CreatedAtUtc { get; set; }
    public DateTime? UpdatedAtUtc { get; set; }
}

public sealed record CreateKnowledgeArticleRequest(
    string Title,
    string? Summary,
    string Body,
    int? CategoryId,
    KnowledgeArticleStatus Status,
    string? AuthorId);

public sealed record UpdateKnowledgeArticleRequest(
    int Id,
    string Title,
    string? Summary,
    string Body,
    int? CategoryId,
    KnowledgeArticleStatus Status);
