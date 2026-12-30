namespace DeskFlow.Application.Interfaces;

public interface IAttachmentStorage
{
    Task SaveAsync(string storedFileName, Stream content, CancellationToken cancellationToken = default);
    Task<Stream?> OpenReadAsync(string storedFileName, CancellationToken cancellationToken = default);
    Task DeleteAsync(string storedFileName, CancellationToken cancellationToken = default);
}
