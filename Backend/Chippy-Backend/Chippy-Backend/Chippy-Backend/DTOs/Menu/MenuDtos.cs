using System.ComponentModel.DataAnnotations;
using Chippy_Backend.Models;

namespace Chippy_Backend.DTOs.Menu
{
    // Category DTOs
    public class CreateCategoryRequest
    {
        [Required]
        [MaxLength(100)]
        public string Name { get; set; } = string.Empty;

        [MaxLength(500)]
        public string? Description { get; set; }
    }

    public class UpdateCategoryRequest
    {
        [Required]
        [MaxLength(100)]
        public string Name { get; set; } = string.Empty;

        [MaxLength(500)]
        public string? Description { get; set; }
    }

    public class CategoryResponse
    {
        public int Id { get; set; }
        public string Name { get; set; } = string.Empty;
        public string? Description { get; set; }
        public DateTime CreatedAt { get; set; }
        public DateTime? UpdatedAt { get; set; }
        public int ItemCount { get; set; }
    }

    // Menu Item DTOs
    public class CreateMenuItemRequest
    {
        [Required]
        [MaxLength(100)]
        public string Name { get; set; } = string.Empty;

        [MaxLength(500)]
        public string? Description { get; set; }

        [Required]
        [Range(0.01, 9999.99)]
        public decimal Price { get; set; }

        [Required]
        public int CategoryId { get; set; }

        public ItemStatus Status { get; set; } = ItemStatus.Available;

        public IFormFile? Image { get; set; }
    }

    public class UpdateMenuItemRequest
    {
        [Required]
        [MaxLength(100)]
        public string Name { get; set; } = string.Empty;

        [MaxLength(500)]
        public string? Description { get; set; }

        [Required]
        [Range(0.01, 9999.99)]
        public decimal Price { get; set; }

        [Required]
        public int CategoryId { get; set; }

        public ItemStatus Status { get; set; }

        public IFormFile? Image { get; set; }
    }

    public class MenuItemResponse
    {
        public int Id { get; set; }
        public string Name { get; set; } = string.Empty;
        public string? Description { get; set; }
        public decimal Price { get; set; }
        public string? ImagePath { get; set; }
        public ItemStatus Status { get; set; }
        public int CategoryId { get; set; }
        public string CategoryName { get; set; } = string.Empty;
        public DateTime CreatedAt { get; set; }
        public DateTime? UpdatedAt { get; set; }
    }

    public class MenuWithCategoriesResponse
    {
        public List<CategoryResponse> Categories { get; set; } = new List<CategoryResponse>();
        public List<MenuItemResponse> Items { get; set; } = new List<MenuItemResponse>();
    }

    public class CategoryWithItemsResponse
    {
        public int Id { get; set; }
        public string Name { get; set; } = string.Empty;
        public string? Description { get; set; }
        public DateTime CreatedAt { get; set; }
        public DateTime? UpdatedAt { get; set; }
        public int ItemCount { get; set; }
        public List<MenuItemResponse> Items { get; set; } = new List<MenuItemResponse>();
    }

    public class EnhancedMenuResponse
    {
        public List<CategoryWithItemsResponse> Categories { get; set; } = new List<CategoryWithItemsResponse>();
    }
}
