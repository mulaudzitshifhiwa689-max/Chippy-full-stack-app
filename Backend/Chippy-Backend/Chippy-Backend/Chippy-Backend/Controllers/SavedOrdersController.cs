using Chippy_Backend.Data;
using Chippy_Backend.DTOs.SavedOrders;
using Chippy_Backend.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Security.Claims;

namespace Chippy_Backend.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    [Authorize]
    public class SavedOrdersController : ControllerBase
    {
        private readonly AppDbContext _context;
        private readonly UserManager<ApplicationUser> _userManager;
        private readonly ILogger<SavedOrdersController> _logger;

        public SavedOrdersController(AppDbContext context, UserManager<ApplicationUser> userManager, ILogger<SavedOrdersController> logger)
        {
            _context = context;
            _userManager = userManager;
            _logger = logger;
        }

        [HttpPost("save")]
        public async Task<IActionResult> SaveOrder([FromBody] SaveOrderRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            // Verify the order exists and belongs to this user
            var originalOrder = await _context.Orders
                .Include(o => o.OrderItems)
                .ThenInclude(oi => oi.MenuItem)
                .FirstOrDefaultAsync(o => o.Id == request.OriginalOrderId);

            if (originalOrder == null)
            {
                return NotFound(new { message = "Order not found" });
            }

            if (originalOrder.CustomerId != userId)
            {
                return BadRequest("You can only save your own orders");
            }

            // Check if this order is already saved with this name
            var existingSavedOrder = await _context.SavedOrders
                .FirstOrDefaultAsync(so => so.UserId == userId && so.Name == request.Name);

            if (existingSavedOrder != null)
            {
                return BadRequest(new { message = "You already have a saved order with this name" });
            }

            var savedOrder = new SavedOrder
            {
                UserId = userId,
                OriginalOrderId = request.OriginalOrderId,
                Name = request.Name,
                Notes = request.Notes,
                CreatedAt = DateTime.UtcNow,
                LastUsedAt = DateTime.UtcNow,
                UseCount = 0
            };

            _context.SavedOrders.Add(savedOrder);
            await _context.SaveChangesAsync();

            return Ok(new { message = "Order saved successfully", savedOrderId = savedOrder.Id });
        }

        [HttpGet("my-saved-orders")]
        public async Task<IActionResult> GetMySavedOrders()
        {
            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var savedOrders = await _context.SavedOrders
                .Include(so => so.OriginalOrder)
                .ThenInclude(o => o.OrderItems)
                .ThenInclude(oi => oi.MenuItem)
                .Where(so => so.UserId == userId)
                .OrderByDescending(so => so.LastUsedAt)
                .Select(so => new SavedOrderResponse
                {
                    Id = so.Id,
                    UserId = so.UserId,
                    OriginalOrderId = so.OriginalOrderId,
                    Name = so.Name,
                    Notes = so.Notes,
                    CreatedAt = so.CreatedAt,
                    LastUsedAt = so.LastUsedAt,
                    UseCount = so.UseCount,
                    OrderDate = so.OriginalOrder.CreatedAt.ToString("yyyy-MM-dd"),
                    Total = so.OriginalOrder.Total,
                    ItemNames = so.OriginalOrder.OrderItems.Select(oi => oi.MenuItem.Name).ToList()
                })
                .ToListAsync();

            return Ok(savedOrders);
        }

        [HttpPost("reorder")]
        public async Task<IActionResult> ReorderFromSaved([FromBody] ReorderFromSavedRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            // Get the saved order
            var savedOrder = await _context.SavedOrders
                .Include(so => so.OriginalOrder)
                .ThenInclude(o => o.OrderItems)
                .FirstOrDefaultAsync(so => so.Id == request.SavedOrderId && so.UserId == userId);

            if (savedOrder == null)
            {
                return NotFound(new { message = "Saved order not found" });
            }

            try
            {
                // Create new order based on saved order
                var newOrder = new Order
                {
                    CustomerId = userId,
                    DeliveryAddress = request.DeliveryAddress,
                    DeliveryInstructions = request.DeliveryInstructions,
                    CustomerLatitude = request.CustomerLatitude,
                    CustomerLongitude = request.CustomerLongitude,
                    Subtotal = savedOrder.OriginalOrder.Subtotal,
                    DeliveryFee = savedOrder.OriginalOrder.DeliveryFee,
                    Total = savedOrder.OriginalOrder.Total,
                    PaymentMethod = savedOrder.OriginalOrder.PaymentMethod,
                    Status = OrderStatus.Pending,
                    PaymentStatus = PaymentStatus.Pending,
                    CreatedAt = DateTime.UtcNow,
                    UpdatedAt = DateTime.UtcNow,
                    OrderItems = savedOrder.OriginalOrder.OrderItems.Select(oi => new OrderItem
                    {
                        MenuItemId = oi.MenuItemId,
                        Quantity = oi.Quantity,
                        UnitPrice = oi.UnitPrice,
                        TotalPrice = oi.TotalPrice,
                        CreatedAt = DateTime.UtcNow
                    }).ToList()
                };

                _context.Orders.Add(newOrder);
                
                // Update saved order stats
                savedOrder.LastUsedAt = DateTime.UtcNow;
                savedOrder.UseCount++;

                await _context.SaveChangesAsync();

                return Ok(new
                {
                    message = "Order placed successfully",
                    orderId = newOrder.Id,
                    total = newOrder.Total
                });
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Error creating reorder from saved order {request.SavedOrderId}");
                return StatusCode(500, new { message = "Error creating order" });
            }
        }

        [HttpPut("{id}")]
        public async Task<IActionResult> UpdateSavedOrder(int id, [FromBody] UpdateSavedOrderRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var savedOrder = await _context.SavedOrders
                .FirstOrDefaultAsync(so => so.Id == id && so.UserId == userId);

            if (savedOrder == null)
            {
                return NotFound(new { message = "Saved order not found" });
            }

            savedOrder.Name = request.Name;
            savedOrder.Notes = request.Notes;

            await _context.SaveChangesAsync();

            return Ok(new { message = "Saved order updated successfully" });
        }

        [HttpDelete("{id}")]
        public async Task<IActionResult> DeleteSavedOrder(int id)
        {
            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var savedOrder = await _context.SavedOrders
                .FirstOrDefaultAsync(so => so.Id == id && so.UserId == userId);

            if (savedOrder == null)
            {
                return NotFound(new { message = "Saved order not found" });
            }

            _context.SavedOrders.Remove(savedOrder);
            await _context.SaveChangesAsync();

            return Ok(new { message = "Saved order deleted successfully" });
        }

        [HttpGet("recent")]
        public async Task<IActionResult> GetRecentUsedOrders(int limit = 10)
        {
            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var recentOrders = await _context.SavedOrders
                .Include( so => so.OriginalOrder)
                .ThenInclude(o => o.OrderItems)
                .ThenInclude(oi => oi.MenuItem)
                .Where(so => so.UserId == userId && so.UseCount > 0)
                .OrderByDescending(so => so.LastUsedAt)
                .Take(limit)
                .Select(so => new SavedOrderResponse
                {
                    Id = so.Id,
                    UserId = so.UserId,
                    OriginalOrderId = so.OriginalOrderId,
                    Name = so.Name,
                    Notes = so.Notes,
                    CreatedAt = so.CreatedAt,
                    LastUsedAt = so.LastUsedAt,
                    UseCount = so.UseCount,
                    OrderDate = so.OriginalOrder.CreatedAt.ToString("yyyy-MM-dd"),
                    Total = so.OriginalOrder.Total,
                    ItemNames = so.OriginalOrder.OrderItems.Select(oi => oi.MenuItem.Name).ToList()
                })
                .ToListAsync();

            return Ok(recentOrders);
        }
    }
}
