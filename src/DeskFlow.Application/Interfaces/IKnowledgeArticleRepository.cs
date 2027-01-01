using DeskFlow.Application.DTOs;
using DeskFlow.Domain.Enums;

namespace DeskFlow.Application.Interfaces;

public interface IKnowledgeArticleRepository
{
    Task<IReadOnlyList<KnowledgeArticleDto>> GetPublishedAsync(string? search, int? categoryId, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<KnowledgeArticleDto>> GetManageAsync(string? search, int? categoryId, KnowledgeArticleStatus? status, CancellationToken cancellationToken = default);
    Task<KnowledgeArticleDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default);
    Task<int> CreateAsync(CreateKnowledgeArticleRequest request, CancellationToken cancellationToken = default);
    Task<bool> UpdateAsync(UpdateKnowledgeArticleRequest request, CancellationToken cancellationToken = default);
    Task<bool> DeleteAsync(int id, CancellationToken cancellationToken = default);
}
