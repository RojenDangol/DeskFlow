using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;

namespace DeskFlow.Application.Services;

public sealed class TicketSatisfactionService(ITicketSatisfactionRepository repository) : ITicketSatisfactionService
{
    public Task<TicketSatisfactionDto?> GetByTicketAsync(int ticketId, CancellationToken cancellationToken = default)
        => repository.GetByTicketAsync(ticketId, cancellationToken);

    public Task<int> SubmitAsync(SubmitTicketSatisfactionRequest request, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(request);
        ArgumentOutOfRangeException.ThrowIfNegativeOrZero(request.TicketId);
        if (string.IsNullOrWhiteSpace(request.RequesterId)) throw new ArgumentException("Requester is required.", nameof(request));
        if (request.Rating < 1 || request.Rating > 5) throw new ArgumentException("Rating must be between 1 and 5.", nameof(request));

        var normalized = request with
        {
            RequesterId = request.RequesterId.Trim(),
            Comment = string.IsNullOrWhiteSpace(request.Comment) ? null : request.Comment.Trim()
        };
        if (normalized.Comment?.Length > 1000) throw new ArgumentException("Comment is too long (max 1000 characters).", nameof(request));
        return repository.CreateAsync(normalized, cancellationToken);
    }
}
