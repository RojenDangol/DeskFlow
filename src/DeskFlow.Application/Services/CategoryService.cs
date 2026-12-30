using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;

namespace DeskFlow.Application.Services;

public sealed class CategoryService(ICategoryRepository repository) : ICategoryService
{
    public Task<IReadOnlyList<CategoryDto>> GetAllAsync(CancellationToken cancellationToken = default)
        => repository.GetAllAsync(cancellationToken);

    public Task<CategoryDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default)
        => repository.GetByIdAsync(id, cancellationToken);

    public async Task<int> CreateAsync(CreateCategoryRequest request, CancellationToken cancellationToken = default)
    {
        ValidateName(request.Name);
        ValidateDescription(request.Description);
        return await repository.CreateAsync(request, cancellationToken);
    }

    public async Task<bool> UpdateAsync(UpdateCategoryRequest request, CancellationToken cancellationToken = default)
    {
        if (request.Id <= 0)
            throw new ArgumentException("A valid category id is required.", nameof(request));

        ValidateName(request.Name);
        ValidateDescription(request.Description);
        return await repository.UpdateAsync(request, cancellationToken);
    }

    public async Task<bool> DeactivateAsync(int id, CancellationToken cancellationToken = default)
    {
        if (id <= 0)
            throw new ArgumentException("A valid category id is required.", nameof(id));

        return await repository.DeactivateAsync(id, cancellationToken);
    }

    private static void ValidateName(string name)
    {
        if (string.IsNullOrWhiteSpace(name))
            throw new ArgumentException("Category name is required.", nameof(name));

        if (name.Trim().Length > 100)
            throw new ArgumentException("Category name cannot exceed 100 characters.", nameof(name));
    }

    private static void ValidateDescription(string? description)
    {
        if (description is not null && description.Length > 500)
            throw new ArgumentException("Description cannot exceed 500 characters.", nameof(description));
    }
}
