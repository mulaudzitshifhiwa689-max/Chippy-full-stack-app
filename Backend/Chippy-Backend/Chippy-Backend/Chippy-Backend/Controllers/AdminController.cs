using Chippy_Backend.Data;
using Chippy_Backend.DTOs.Admin;
using Chippy_Backend.DTOs.Menu;
using Chippy_Backend.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace Chippy_Backend.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    [Authorize(Roles = Roles.Admin)]
    public class AdminController : ControllerBase
    {
        private readonly UserManager<ApplicationUser> _userManager;
        private readonly IWebHostEnvironment _environment;
        private readonly AppDbContext _context;

        public AdminController(UserManager<ApplicationUser> userManager, IWebHostEnvironment environment, AppDbContext context)
        {
            _userManager = userManager;
            _environment = environment;
            _context = context;
        }

        [HttpGet("users")]
        public async Task<IActionResult> GetAllUsers()
        {
            var users = await _userManager.Users
                .Select(u => new
                {
                    u.Id,
                    u.Email,
                    u.FirstName,
                    u.LastName,
                    u.PhoneNumber,
                    u.IsPhoneVerified,
                    u.BirthDate,
                    u.ProfileImagePath
                })
                .ToListAsync();

            return Ok(users);
        }

        [HttpGet("users/{id}")]
        public async Task<IActionResult> GetUser(string id)
        {
            var user = await _userManager.FindByIdAsync(id);
            if (user == null)
            {
                return NotFound();
            }

            var roles = await _userManager.GetRolesAsync(user);

            return Ok(new
            {
                user.Id,
                user.Email,
                user.FirstName,
                user.LastName,
                user.PhoneNumber,
                user.IsPhoneVerified,
                user.BirthDate,
                user.ProfileImagePath,
                Roles = roles
            });
        }

        [HttpPost("users/{id}/roles")]
        public async Task<IActionResult> AssignRole(string id, [FromBody] string role)
        {
            var user = await _userManager.FindByIdAsync(id);
            if (user == null)
            {
                return NotFound();
            }

            var validRoles = new[] { Roles.Customer, Roles.DeliveryDriver, Roles.Admin };
            if (!validRoles.Contains(role))
            {
                return BadRequest(new { message = "Invalid role" });
            }

            var result = await _userManager.AddToRoleAsync(user, role);
            if (!result.Succeeded)
            {
                return BadRequest(result.Errors);
            }

            return Ok(new { message = "Role assigned successfully" });
        }

        [HttpDelete("users/{id}/roles/{role}")]
        public async Task<IActionResult> RemoveRole(string id, string role)
        {
            var user = await _userManager.FindByIdAsync(id);
            if (user == null)
            {
                return NotFound();
            }

            var result = await _userManager.RemoveFromRoleAsync(user, role);
            if (!result.Succeeded)
            {
                return BadRequest(result.Errors);
            }

            return Ok(new { message = "Role removed successfully" });
        }

        [HttpPost("drivers")]
        public async Task<IActionResult> CreateDriver([FromForm] CreateDriverRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            // Check if email already exists
            var existingUser = await _userManager.FindByEmailAsync(request.Email);
            if (existingUser != null)
            {
                return Conflict(new { message = "Email already in use" });
            }

            try
            {
                // Create the driver user
                var driver = new ApplicationUser
                {
                    UserName = request.Email,
                    Email = request.Email,
                    FirstName = request.FirstName,
                    LastName = request.LastName,
                    PhoneNumber = request.PhoneNumber,
                    BirthDate = request.BirthDate,
                    EmailConfirmed = true,
                    IsPhoneVerified = true // Admin creates verified drivers
                };

                // Handle profile picture upload
                if (request.ProfilePicture != null)
                {
                    var uploadsFolder = Path.Combine(_environment.WebRootPath, "uploads", "profiles");
                    if (!Directory.Exists(uploadsFolder))
                    {
                        Directory.CreateDirectory(uploadsFolder);
                    }

                    var fileName = $"{driver.Id}_{Guid.NewGuid()}{Path.GetExtension(request.ProfilePicture.FileName)}";
                    var filePath = Path.Combine(uploadsFolder, fileName);

                    using (var stream = new FileStream(filePath, FileMode.Create))
                    {
                        await request.ProfilePicture.CopyToAsync(stream);
                    }

                    driver.ProfileImagePath = $"/uploads/profiles/{fileName}";
                }

                // Create the user
                var result = await _userManager.CreateAsync(driver, request.Password);
                if (!result.Succeeded)
                {
                    return BadRequest(new { message = "Failed to create driver", errors = result.Errors });
                }

                // Assign DeliveryDriver role
                var roleResult = await _userManager.AddToRoleAsync(driver, Roles.DeliveryDriver);
                if (!roleResult.Succeeded)
                {
                    // If role assignment fails, delete the user
                    await _userManager.DeleteAsync(driver);
                    return BadRequest(new { message = "Failed to assign driver role", errors = roleResult.Errors });
                }

                var response = new DriverResponse
                {
                    Id = driver.Id,
                    Email = driver.Email ?? string.Empty,
                    FirstName = driver.FirstName,
                    LastName = driver.LastName,
                    PhoneNumber = driver.PhoneNumber ?? string.Empty,
                    BirthDate = driver.BirthDate?.ToString("yyyy-MM-dd"),
                    ProfileImagePath = driver.ProfileImagePath,
                    IsPhoneVerified = driver.IsPhoneVerified,
                    CreatedAt = DateTime.UtcNow
                };

                return CreatedAtAction(nameof(GetUser), new { id = driver.Id }, response);
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { message = "An error occurred while creating the driver", error = ex.Message });
            }
        }

        [HttpPost("chefs")]
        public async Task<IActionResult> CreateChef([FromForm] CreateChefRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            // Check if email already exists
            var existingUser = await _userManager.FindByEmailAsync(request.Email);
            if (existingUser != null)
            {
                return Conflict(new { message = "Email already in use" });
            }

            try
            {
                // Create the chef user
                var chef = new ApplicationUser
                {
                    UserName = request.Email,
                    Email = request.Email,
                    FirstName = request.FirstName,
                    LastName = request.LastName,
                    PhoneNumber = request.PhoneNumber,
                    BirthDate = request.BirthDate,
                    EmailConfirmed = true,
                    IsPhoneVerified = true // Admin creates verified chefs
                };

                // Handle profile picture upload
                if (request.ProfilePicture != null)
                {
                    var uploadsFolder = Path.Combine(_environment.WebRootPath, "uploads", "profiles");
                    if (!Directory.Exists(uploadsFolder))
                    {
                        Directory.CreateDirectory(uploadsFolder);
                    }

                    var fileName = $"{chef.Id}_{Guid.NewGuid()}{Path.GetExtension(request.ProfilePicture.FileName)}";
                    var filePath = Path.Combine(uploadsFolder, fileName);

                    using (var stream = new FileStream(filePath, FileMode.Create))
                    {
                        await request.ProfilePicture.CopyToAsync(stream);
                    }

                    chef.ProfileImagePath = $"/uploads/profiles/{fileName}";
                }

                // Create the user
                var result = await _userManager.CreateAsync(chef, request.Password);
                if (!result.Succeeded)
                {
                    return BadRequest(new { message = "Failed to create chef", errors = result.Errors });
                }

                // Assign Chef role
                var roleResult = await _userManager.AddToRoleAsync(chef, Roles.Chef);
                if (!roleResult.Succeeded)
                {
                    // If role assignment fails, delete the user
                    await _userManager.DeleteAsync(chef);
                    return BadRequest(new { message = "Failed to assign chef role", errors = roleResult.Errors });
                }

                var response = new ChefResponse
                {
                    Id = chef.Id,
                    Email = chef.Email ?? string.Empty,
                    FirstName = chef.FirstName,
                    LastName = chef.LastName,
                    PhoneNumber = chef.PhoneNumber ?? string.Empty,
                    BirthDate = chef.BirthDate?.ToString("yyyy-MM-dd"),
                    ProfileImagePath = chef.ProfileImagePath,
                    IsPhoneVerified = chef.IsPhoneVerified,
                    CreatedAt = DateTime.UtcNow
                };

                return CreatedAtAction(nameof(GetUser), new { id = chef.Id }, response);
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { message = "An error occurred while creating the chef", error = ex.Message });
            }
        }

        [HttpGet("drivers")]
        public async Task<IActionResult> GetAllDrivers()
        {
            var drivers = await _userManager.GetUsersInRoleAsync(Roles.DeliveryDriver);
            
            var response = drivers.Select(driver => new DriverResponse
            {
                Id = driver.Id,
                Email = driver.Email ?? string.Empty,
                FirstName = driver.FirstName,
                LastName = driver.LastName,
                PhoneNumber = driver.PhoneNumber ?? string.Empty,
                BirthDate = driver.BirthDate?.ToString("yyyy-MM-dd"),
                ProfileImagePath = driver.ProfileImagePath,
                IsPhoneVerified = driver.IsPhoneVerified,
                CreatedAt = DateTime.UtcNow // You might want to add a CreatedAt field to ApplicationUser
            }).ToList();

            return Ok(response);
        }

        [HttpGet("chefs")]
        public async Task<IActionResult> GetAllChefs()
        {
            var chefs = await _userManager.GetUsersInRoleAsync(Roles.Chef);
            
            var response = chefs.Select(chef => new ChefResponse
            {
                Id = chef.Id,
                Email = chef.Email ?? string.Empty,
                FirstName = chef.FirstName,
                LastName = chef.LastName,
                PhoneNumber = chef.PhoneNumber ?? string.Empty,
                BirthDate = chef.BirthDate?.ToString("yyyy-MM-dd"),
                ProfileImagePath = chef.ProfileImagePath,
                IsPhoneVerified = chef.IsPhoneVerified,
                CreatedAt = DateTime.UtcNow // You might want to add a CreatedAt field to ApplicationUser
            }).ToList();

            return Ok(response);
        }

        [HttpDelete("drivers/{id}")]
        public async Task<IActionResult> DeleteDriver(string id)
        {
            var driver = await _userManager.FindByIdAsync(id);
            if (driver == null)
            {
                return NotFound();
            }

            // Check if user is actually a delivery driver
            var roles = await _userManager.GetRolesAsync(driver);
            if (!roles.Contains(Roles.DeliveryDriver))
            {
                return BadRequest(new { message = "User is not a delivery driver" });
            }

            var result = await _userManager.DeleteAsync(driver);
            if (!result.Succeeded)
            {
                return BadRequest(new { message = "Failed to delete driver", errors = result.Errors });
            }

            return Ok(new { message = "Driver deleted successfully" });
        }

        // Menu Category Management
        [HttpPost("categories")]
        public async Task<IActionResult> CreateCategory([FromBody] CreateCategoryRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            var category = new MenuCategory
            {
                Name = request.Name,
                Description = request.Description
            };

            _context.MenuCategories.Add(category);
            await _context.SaveChangesAsync();

            var response = new CategoryResponse
            {
                Id = category.Id,
                Name = category.Name,
                Description = category.Description,
                CreatedAt = category.CreatedAt,
                UpdatedAt = category.UpdatedAt,
                ItemCount = 0
            };

            return CreatedAtAction(nameof(GetCategory), new { id = category.Id }, response);
        }

        [HttpGet("categories")]
        public async Task<IActionResult> GetAllCategories()
        {
            var categories = await _context.MenuCategories
                .Select(c => new CategoryResponse
                {
                    Id = c.Id,
                    Name = c.Name,
                    Description = c.Description,
                    CreatedAt = c.CreatedAt,
                    UpdatedAt = c.UpdatedAt,
                    ItemCount = c.MenuItems.Count
                })
                .ToListAsync();

            return Ok(categories);
        }

        [HttpGet("categories/{id}")]
        public async Task<IActionResult> GetCategory(int id)
        {
            var category = await _context.MenuCategories.FindAsync(id);
            if (category == null)
            {
                return NotFound();
            }

            var response = new CategoryResponse
            {
                Id = category.Id,
                Name = category.Name,
                Description = category.Description,
                CreatedAt = category.CreatedAt,
                UpdatedAt = category.UpdatedAt,
                ItemCount = category.MenuItems.Count
            };

            return Ok(response);
        }

        [HttpPut("categories/{id}")]
        public async Task<IActionResult> UpdateCategory(int id, [FromBody] UpdateCategoryRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            var category = await _context.MenuCategories.FindAsync(id);
            if (category == null)
            {
                return NotFound();
            }

            category.Name = request.Name;
            category.Description = request.Description;
            category.UpdatedAt = DateTime.UtcNow;

            await _context.SaveChangesAsync();

            var response = new CategoryResponse
            {
                Id = category.Id,
                Name = category.Name,
                Description = category.Description,
                CreatedAt = category.CreatedAt,
                UpdatedAt = category.UpdatedAt,
                ItemCount = category.MenuItems.Count
            };

            return Ok(response);
        }

        [HttpDelete("categories/{id}")]
        public async Task<IActionResult> DeleteCategory(int id)
        {
            var category = await _context.MenuCategories.FindAsync(id);
            if (category == null)
            {
                return NotFound();
            }

            _context.MenuCategories.Remove(category);
            await _context.SaveChangesAsync();

            return Ok(new { message = "Category deleted successfully" });
        }

        // Menu Item Management
        [HttpPost("menu-items")]
        public async Task<IActionResult> CreateMenuItem([FromForm] CreateMenuItemRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            // Check if category exists
            var category = await _context.MenuCategories.FindAsync(request.CategoryId);
            if (category == null)
            {
                return BadRequest(new { message = "Category not found" });
            }

            var menuItem = new MenuItem
            {
                Name = request.Name,
                Description = request.Description,
                Price = request.Price,
                CategoryId = request.CategoryId,
                Status = request.Status
            };

            // Handle image upload
            if (request.Image != null)
            {
                var uploadsFolder = Path.Combine(_environment.WebRootPath, "uploads", "menu");
                if (!Directory.Exists(uploadsFolder))
                {
                    Directory.CreateDirectory(uploadsFolder);
                }

                var fileName = $"{menuItem.Id}_{Guid.NewGuid()}{Path.GetExtension(request.Image.FileName)}";
                var filePath = Path.Combine(uploadsFolder, fileName);

                using (var stream = new FileStream(filePath, FileMode.Create))
                {
                    await request.Image.CopyToAsync(stream);
                }

                menuItem.ImagePath = $"/uploads/menu/{fileName}";
            }

            _context.MenuItems.Add(menuItem);
            await _context.SaveChangesAsync();

            var response = new MenuItemResponse
            {
                Id = menuItem.Id,
                Name = menuItem.Name,
                Description = menuItem.Description,
                Price = menuItem.Price,
                ImagePath = menuItem.ImagePath,
                Status = menuItem.Status,
                CategoryId = menuItem.CategoryId,
                CategoryName = category.Name,
                CreatedAt = menuItem.CreatedAt,
                UpdatedAt = menuItem.UpdatedAt
            };

            return CreatedAtAction(nameof(GetMenuItem), new { id = menuItem.Id }, response);
        }

        [HttpGet("menu-items")]
        public async Task<IActionResult> GetAllMenuItems()
        {
            var menuItems = await _context.MenuItems
                .Include(mi => mi.Category)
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

        [HttpGet("menu-items/{id}")]
        public async Task<IActionResult> GetMenuItem(int id)
        {
            var menuItem = await _context.MenuItems
                .Include(mi => mi.Category)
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

        [HttpPut("menu-items/{id}")]
        public async Task<IActionResult> UpdateMenuItem(int id, [FromForm] UpdateMenuItemRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            var menuItem = await _context.MenuItems.FindAsync(id);
            if (menuItem == null)
            {
                return NotFound();
            }

            // Check if category exists
            var category = await _context.MenuCategories.FindAsync(request.CategoryId);
            if (category == null)
            {
                return BadRequest(new { message = "Category not found" });
            }

            menuItem.Name = request.Name;
            menuItem.Description = request.Description;
            menuItem.Price = request.Price;
            menuItem.CategoryId = request.CategoryId;
            menuItem.Status = request.Status;
            menuItem.UpdatedAt = DateTime.UtcNow;

            // Handle image upload
            if (request.Image != null)
            {
                var uploadsFolder = Path.Combine(_environment.WebRootPath, "uploads", "menu");
                if (!Directory.Exists(uploadsFolder))
                {
                    Directory.CreateDirectory(uploadsFolder);
                }

                var fileName = $"{menuItem.Id}_{Guid.NewGuid()}{Path.GetExtension(request.Image.FileName)}";
                var filePath = Path.Combine(uploadsFolder, fileName);

                using (var stream = new FileStream(filePath, FileMode.Create))
                {
                    await request.Image.CopyToAsync(stream);
                }

                menuItem.ImagePath = $"/uploads/menu/{fileName}";
            }

            await _context.SaveChangesAsync();

            var response = new MenuItemResponse
            {
                Id = menuItem.Id,
                Name = menuItem.Name,
                Description = menuItem.Description,
                Price = menuItem.Price,
                ImagePath = menuItem.ImagePath,
                Status = menuItem.Status,
                CategoryId = menuItem.CategoryId,
                CategoryName = category.Name,
                CreatedAt = menuItem.CreatedAt,
                UpdatedAt = menuItem.UpdatedAt
            };

            return Ok(response);
        }

        [HttpDelete("menu-items/{id}")]
        public async Task<IActionResult> DeleteMenuItem(int id)
        {
            var menuItem = await _context.MenuItems.FindAsync(id);
            if (menuItem == null)
            {
                return NotFound();
            }

            _context.MenuItems.Remove(menuItem);
            await _context.SaveChangesAsync();

            return Ok(new { message = "Menu item deleted successfully" });
        }

        [HttpGet("menu")]
        public async Task<IActionResult> GetFullMenu()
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
    }
}
