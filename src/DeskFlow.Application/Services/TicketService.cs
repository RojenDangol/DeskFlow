using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Domain.Enums;

namespace DeskFlow.Application.Services;

public sealed class TicketService(ITicketRepository repository) : ITicketService
{
    public Task<IReadOnlyList<TicketDto>> GetAllAsync(CancellationToken cancellationToken = default)
        => repository.GetAllAsync(cancellationToken);

    public Task<IReadOnlyList<TicketDto>> GetByRequesterAsync(string requesterId, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(requesterId))
            throw new ArgumentException("A valid requester id is required.", nameof(requesterId));

        return repository.GetByRequesterAsync(requesterId, cancellationToken);
    }

    public Task<TicketDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default)
        => repository.GetByIdAsync(id, cancellationToken);

    public async Task<int> CreateAsync(CreateTicketRequest request, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(request.Subject))
            throw new ArgumentException("Subject is required.", nameof(request));

        if (request.Subject.Trim().Length > 200)
            throw new ArgumentException("Subject cannot exceed 200 characters.", nameof(request));

        if (string.IsNullOrWhiteSpace(request.Description))
            throw new ArgumentException("Description is required.", nameof(request));

        if (request.Description.Trim().Length > 20_000)
            throw new ArgumentException("Description cannot exceed 20000 characters.", nameof(request));

        if (!Enum.IsDefined(request.Priority))
            throw new ArgumentException("A valid priority is required.", nameof(request));

        if (request.CategoryId is not null && request.CategoryId <= 0)
            throw new ArgumentException("A valid category id is required.", nameof(request));

        if (string.IsNullOrWhiteSpace(request.RequesterId))
            throw new ArgumentException("A valid requester id is required.", nameof(request));

        return await repository.CreateAsync(request, cancellationToken);
    }

    public async Task<bool> AssignAsync(int id, string assigneeId, string? actorId, CancellationToken cancellationToken = default)
    {
        if (id <= 0)
            throw new ArgumentException("A valid ticket id is required.", nameof(id));

        if (string.IsNullOrWhiteSpace(assigneeId))
            throw new ArgumentException("An assignee is required.", nameof(assigneeId));

        return await repository.AssignAsync(id, assigneeId, NullIfBlank(actorId), cancellationToken);
    }

    public async Task<bool> ChangeStatusAsync(int id, TicketStatus status, string? actorId, CancellationToken cancellationToken = default)
    {
        if (id <= 0)
            throw new ArgumentException("A valid ticket id is required.", nameof(id));

        if (!Enum.IsDefined(status))
            throw new ArgumentException("A valid status is required.", nameof(status));

        return await repository.ChangeStatusAsync(id, (int)status, NullIfBlank(actorId), cancellationToken);
    }

    private static string? NullIfBlank(string? value) => string.IsNullOrWhiteSpace(value) ? null : value;

    public Task<IReadOnlyList<TicketAgentDto>> GetAssignableAgentsAsync(CancellationToken cancellationToken = default)
        => repository.GetAssignableAgentsAsync(cancellationToken);
}
