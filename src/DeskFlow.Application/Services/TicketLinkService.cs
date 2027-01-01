using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;

namespace DeskFlow.Application.Services;

public sealed class TicketLinkService(ITicketLinkRepository repository) : ITicketLinkService
{
    public Task<IReadOnlyList<TicketLinkDto>> GetByTicketAsync(int ticketId, CancellationToken cancellationToken = default)
    {
        ArgumentOutOfRangeException.ThrowIfNegativeOrZero(ticketId);
        return repository.GetByTicketAsync(ticketId, cancellationToken);
    }

    public Task<int> CreateAsync(CreateTicketLinkRequest request, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(request);
        ArgumentOutOfRangeException.ThrowIfNegativeOrZero(request.SourceTicketId);
        ArgumentOutOfRangeException.ThrowIfNegativeOrZero(request.TargetTicketId);
        if (request.SourceTicketId == request.TargetTicketId)
            throw new ArgumentException("A ticket cannot be linked to itself.", nameof(request));
        if (request.LinkType is not (1 or 2))
            throw new ArgumentException("Invalid link type.", nameof(request));

        return repository.CreateAsync(request, cancellationToken);
    }

    public Task<bool> DeleteAsync(int id, string? actorId, CancellationToken cancellationToken = default)
    {
        ArgumentOutOfRangeException.ThrowIfNegativeOrZero(id);
        return repository.DeleteAsync(id, actorId, cancellationToken);
    }
}
