using DeskFlow.Application.Interfaces;

namespace DeskFlow.Infrastructure.Storage;

// Stores uploaded files on local disk outside the web root; downloads are served
// only through the authenticated TicketAttachmentsController.
public sealed class LocalAttachmentStorage(string rootPath) : IAttachmentStorage
{
    private string PathFor(string storedFileName)
        => Path.Combine(rootPath, Path.GetFileName(storedFileName));

    public async Task SaveAsync(string storedFileName, Stream content, CancellationToken cancellationToken = default)
    {
        Directory.CreateDirectory(rootPath);
        var path = PathFor(storedFileName);

        await using var target = new FileStream(
            path,
            FileMode.CreateNew,
            FileAccess.Write,
            FileShare.None,
            bufferSize: 81_920,
            useAsync: true);

        await content.CopyToAsync(target, cancellationToken);
    }

    public Task<Stream?> OpenReadAsync(string storedFileName, CancellationToken cancellationToken = default)
    {
        var path = PathFor(storedFileName);
        if (!File.Exists(path))
            return Task.FromResult<Stream?>(null);

        Stream stream = new FileStream(
            path,
            FileMode.Open,
            FileAccess.Read,
            FileShare.Read,
            bufferSize: 81_920,
            useAsync: true);

        return Task.FromResult<Stream?>(stream);
    }

    public Task DeleteAsync(string storedFileName, CancellationToken cancellationToken = default)
    {
        var path = PathFor(storedFileName);
        if (File.Exists(path))
            File.Delete(path);

        return Task.CompletedTask;
    }
}
