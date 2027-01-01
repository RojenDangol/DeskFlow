using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;

namespace DeskFlow.Application.Services;

public sealed class CannedResponseService(ICannedResponseRepository repository) : ICannedResponseService
{
    public Task<IReadOnlyList<CannedResponseDto>> GetAllAsync(CancellationToken cancellationToken = default)
        => repository.GetAllAsync(cancellationToken);

    public Task<IReadOnlyList<CannedResponseDto>> GetActiveAsync(CancellationToken cancellationToken = default)
        => repository.GetActiveAsync(cancellationToken);

    public Task<CannedResponseDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default)
        => repository.GetByIdAsync(id, cancellationToken);

    public async Task<int> CreateAsync(CreateCannedResponseRequest request, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(request);
        Validate(request.Title, request.Body);
        return await repository.CreateAsync(request with { Title = request.Title.Trim(), Body = request.Body.Trim() }, cancellationToken);
    }

    public async Task<bool> UpdateAsync(UpdateCannedResponseRequest request, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(request);
        ArgumentOutOfRangeException.ThrowIfNegativeOrZero(request.Id);
        Validate(request.Title, request.Body);
        return await repository.UpdateAsync(request with { Title = request.Title.Trim(), Body = request.Body.Trim() }, cancellationToken);
    }

    public Task<bool> DeactivateAsync(int id, CancellationToken cancellationToken = default)
    {
        ArgumentOutOfRangeException.ThrowIfNegativeOrZero(id);
        return repository.DeactivateAsync(id, cancellationToken);
    }

    private static void Validate(string title, string body)
    {
        if (string.IsNullOrWhiteSpace(title))
            throw new ArgumentException("Title is required.", nameof(title));
        if (title.Trim().Length > 120)
            throw new ArgumentException("Title cannot exceed 120 characters.", nameof(title));
        if (string.IsNullOrWhiteSpace(body))
            throw new ArgumentException("Template body is required.", nameof(body));
        if (body.Trim().Length > 10000)
            throw new ArgumentException("Template body cannot exceed 10000 characters.", nameof(body));
    }
}
