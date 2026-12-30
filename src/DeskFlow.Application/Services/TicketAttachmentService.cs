using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;

namespace DeskFlow.Application.Services;

public sealed class TicketAttachmentService(
    ITicketAttachmentRepository repository,
    IAttachmentStorage storage) : ITicketAttachmentService
{
    public const long MaxFileSizeBytes = 10 * 1024 * 1024; // 10 MB

    private static readonly HashSet<string> AllowedExtensions = new(StringComparer.OrdinalIgnoreCase)
    {
        ".png", ".jpg", ".jpeg", ".gif", ".pdf", ".txt", ".log", ".csv", ".docx", ".xlsx", ".zip"
    };

    public Task<IReadOnlyList<TicketAttachmentDto>> GetByTicketAsync(int ticketId, CancellationToken cancellationToken = default)
    {
        if (ticketId <= 0)
            throw new ArgumentException("A valid ticket id is required.", nameof(ticketId));

        return repository.GetByTicketAsync(ticketId, cancellationToken);
    }

    public Task<TicketAttachmentDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default)
        => repository.GetByIdAsync(id, cancellationToken);

    public async Task<int> UploadAsync(
        int ticketId,
        string uploadedById,
        string fileName,
        string? contentType,
        long fileSizeBytes,
        Stream content,
        CancellationToken cancellationToken = default)
    {
        if (ticketId <= 0)
            throw new ArgumentException("A valid ticket id is required.", nameof(ticketId));

        if (string.IsNullOrWhiteSpace(uploadedById))
            throw new ArgumentException("A valid uploader is required.", nameof(uploadedById));

        var safeName = Path.GetFileName(fileName ?? string.Empty).Trim();
        if (string.IsNullOrWhiteSpace(safeName))
            throw new ArgumentException("A file name is required.", nameof(fileName));

        if (safeName.Length > 255)
            throw new ArgumentException("File name cannot exceed 255 characters.", nameof(fileName));

        var extension = Path.GetExtension(safeName);
        if (string.IsNullOrEmpty(extension) || !AllowedExtensions.Contains(extension))
            throw new ArgumentException(
                "This file type is not allowed. Allowed types: png, jpg, jpeg, gif, pdf, txt, log, csv, docx, xlsx, zip.",
                nameof(fileName));

        if (fileSizeBytes <= 0)
            throw new ArgumentException("File is empty.", nameof(fileSizeBytes));

        if (fileSizeBytes > MaxFileSizeBytes)
            throw new ArgumentException("File cannot exceed 10 MB.", nameof(fileSizeBytes));

        var storedFileName = $"{Guid.NewGuid():N}{extension.ToLowerInvariant()}";
        var resolvedContentType = string.IsNullOrWhiteSpace(contentType) || contentType.Trim().Length > 100
            ? "application/octet-stream"
            : contentType.Trim();

        await storage.SaveAsync(storedFileName, content, cancellationToken);

        try
        {
            return await repository.CreateAsync(
                new CreateTicketAttachmentRequest(
                    ticketId,
                    uploadedById,
                    safeName,
                    storedFileName,
                    resolvedContentType,
                    fileSizeBytes),
                cancellationToken);
        }
        catch
        {
            // Keep file storage and database metadata consistent if the insert fails.
            await storage.DeleteAsync(storedFileName, CancellationToken.None);
            throw;
        }
    }

    public async Task<bool> DeleteAsync(int id, CancellationToken cancellationToken = default)
    {
        if (id <= 0)
            throw new ArgumentException("A valid attachment id is required.", nameof(id));

        var attachment = await repository.GetByIdAsync(id, cancellationToken);
        if (attachment is null)
            return false;

        var deleted = await repository.DeleteAsync(id, cancellationToken);
        if (deleted)
            await storage.DeleteAsync(attachment.StoredFileName, cancellationToken);

        return deleted;
    }
}
