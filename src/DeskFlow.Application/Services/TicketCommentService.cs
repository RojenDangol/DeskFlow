using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;

namespace DeskFlow.Application.Services;

public sealed class TicketCommentService(ITicketCommentRepository repository) : ITicketCommentService
{
    private const int MaxBodyLength = 10_000;

    public Task<IReadOnlyList<TicketCommentDto>> GetByTicketAsync(int ticketId, bool includeInternal, CancellationToken cancellationToken = default)
    {
        if (ticketId <= 0)
            throw new ArgumentException("A valid ticket id is required.", nameof(ticketId));

        return repository.GetByTicketAsync(ticketId, includeInternal, cancellationToken);
    }

    public Task<TicketCommentDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default)
        => repository.GetByIdAsync(id, cancellationToken);

    public async Task<int> CreateAsync(CreateTicketCommentRequest request, bool canPostInternal, CancellationToken cancellationToken = default)
    {
        if (request.TicketId <= 0)
            throw new ArgumentException("A valid ticket id is required.", nameof(request));

        if (string.IsNullOrWhiteSpace(request.AuthorId))
            throw new ArgumentException("A valid author is required.", nameof(request));

        if (string.IsNullOrWhiteSpace(request.Body))
            throw new ArgumentException("Comment cannot be empty.", nameof(request));

        if (request.Body.Trim().Length > MaxBodyLength)
            throw new ArgumentException($"Comment cannot exceed {MaxBodyLength} characters.", nameof(request));

        if (request.IsInternal && !canPostInternal)
            throw new InvalidOperationException("Only staff can add internal notes.");

        return await repository.CreateAsync(request, cancellationToken);
    }

    public async Task<bool> DeleteAsync(int id, string userId, bool isAdmin, CancellationToken cancellationToken = default)
    {
        if (id <= 0)
            throw new ArgumentException("A valid comment id is required.", nameof(id));

        if (string.IsNullOrWhiteSpace(userId))
            throw new ArgumentException("A valid user id is required.", nameof(userId));

        return await repository.DeleteAsync(id, userId, isAdmin, cancellationToken);
    }
}
