using Chippy_Backend.Data;
using Chippy_Backend.DTOs.Menu;
using Chippy_Backend.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace Chippy_Backend.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    public class MenuController : ControllerBase
    {
        private readonly AppDbContext _context;

        public MenuController(AppDbContext context)
        {
            _context = context;
        }

        [HttpGet]
        public async Task<IActionResult> GetMenu()
        {
            var categories = await _context.MenuCategories
                .Select(c => new CategoryResponse
                {
                    Id = c.Id,
                    Name = c.Name,
                    Description = c.Description,
                    CreatedAt = c.CreatedAt,
                    UpdatedAt = c.UpdatedAt,
                    ItemCount = c.MenuItems.Count(mi => mi.Status == ItemStatus.Available)
                })
                .ToListAsync();

            var menuItems = await _context.MenuItems
                .Include(mi => mi.Category)
                .Where(mi => mi.Status == ItemStatus.Available)
                .Select(mi => new MenuItemResponse
                {
                    Id = mi.Id,
                    Name = mi.Name,
                    Description = mi.Description,
                    Price = mi.Price,
                    ImagePath = mi.ImagePath,
                    Status = mi.Status,
                    CategoryId = mi.CategoryId,
                    CategoryName = mi.Category.Name,
                    CreatedAt = mi.CreatedAt,
                    UpdatedAt = mi.UpdatedAt
                })
                .ToListAsync();

            var response = new MenuWithCategoriesResponse
            {
                Categories = categories,
                Items = menuItems
            };

            return Ok(response);
        }

        [HttpGet("categories")]
        public async Task<IActionResult> GetCategories()
        {
            var categories = await _context.MenuCategories
                .Select(c => new CategoryResponse
                {
                    Id = c.Id,
                    Name = c.Name,
                    Description = c.Description,
                    CreatedAt = c.CreatedAt,
                    UpdatedAt = c.UpdatedAt,
                    ItemCount = c.MenuItems.Count(mi => mi.Status == ItemStatus.Available)
                })
                .ToListAsync();

            return Ok(categories);
        }

        [HttpGet("items")]
        public async Task<IActionResult> GetMenuItems()
        {
            var menuItems = await _context.MenuItems
                .Include(mi => mi.Category)
                .Where(mi => mi.Status == ItemStatus.Available)
                .Select(mi => new MenuItemResponse
                {
                    Id = mi.Id,
                    Name = mi.Name,
                    Description = mi.Description,
                    Price = mi.Price,
                    ImagePath = mi.ImagePath,
                    Status = mi.Status,
                    CategoryId = mi.CategoryId,
                    CategoryName = mi.Category.Name,
                    CreatedAt = mi.CreatedAt,
                    UpdatedAt = mi.UpdatedAt
                })
                .ToListAsync();

            return Ok(menuItems);
        }

        [HttpGet("items/{id}")]
        public async Task<IActionResult> GetMenuItem(int id)
        {
            var menuItem = await _context.MenuItems
                .Include(mi => mi.Category)
                .Where(mi => mi.Status == ItemStatus.Available)
                .FirstOrDefaultAsync(mi => mi.Id == id);

            if (menuItem == null)
            {
                return NotFound();
            }

            var response = new MenuItemResponse
            {
                Id = menuItem.Id,
                Name = menuItem.Name,
                Description = menuItem.Description,
                Price = menuItem.Price,
                ImagePath = menuItem.ImagePath,
                Status = menuItem.Status,
                CategoryId = menuItem.CategoryId,
                CategoryName = menuItem.Category.Name,
                CreatedAt = menuItem.CreatedAt,
                UpdatedAt = menuItem.UpdatedAt
            };

            return Ok(response);
        }
    }
}
