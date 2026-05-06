using Chippy_Backend.Data;
using Chippy_Backend.DTOs.Chef;
using Chippy_Backend.Models;
using Chippy_Backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.SignalR;
using Microsoft.EntityFrameworkCore;

namespace Chippy_Backend.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    [Authorize(Roles = Roles.Chef)]
    public class ChefController : ControllerBase
    {
        private readonly AppDbContext _context;
        private readonly IHubContext<Hubs.DeliveryHub> _hubContext;
        private readonly IPushNotificationService _pushNotificationService;
        private readonly IDriverAssignmentService _driverAssignmentService;

        public ChefController(AppDbContext context, IHubContext<Hubs.DeliveryHub> hubContext, IPushNotificationService pushNotificationService, IDriverAssignmentService driverAssignmentService)
        {
            _context = context;
            _hubContext = hubContext;
            _pushNotificationService = pushNotificationService;
            _driverAssignmentService = driverAssignmentService;
        }

        [HttpGet("orders")]
        public async Task<IActionResult> GetAllOrders()
        {
            var orders = await _context.Orders
                .Include(o => o.Customer)
                .Include(o => o.OrderItems)
                .ThenInclude(oi => oi.MenuItem)
                .Where(o => o.Status == OrderStatus.Pending || o.Status == OrderStatus.Confirmed || 
                           o.Status == OrderStatus.Preparing || o.Status == OrderStatus.Ready)
                .OrderByDescending(o => o.CreatedAt)
                .ToListAsync();

            var response = orders.Select(order => new ChefOrderResponse
            {
                Id = order.Id,
                CustomerId = order.CustomerId,
                CustomerName = $"{order.Customer.FirstName} {order.Customer.LastName}",
                CustomerPhone = order.Customer.PhoneNumber ?? string.Empty,
                DeliveryAddress = order.DeliveryAddress,
                DeliveryInstructions = order.DeliveryInstructions,
                Subtotal = order.Subtotal,
                DeliveryFee = order.DeliveryFee,
                Total = order.Total,
                Status = order.Status.ToString(),
                PaymentStatus = order.PaymentStatus.ToString(),
                PaymentMethod = order.PaymentMethod.ToString(),
                CreatedAt = order.CreatedAt,
                UpdatedAt = order.UpdatedAt,
                OrderItems = order.OrderItems.Select(oi => new ChefOrderItemResponse
                {
                    Id = oi.Id,
                    MenuItemId = oi.MenuItemId,
                    MenuItemName = oi.MenuItem.Name,
                    MenuItemDescription = oi.MenuItem.Description,
                    Quantity = oi.Quantity,
                    UnitPrice = oi.UnitPrice,
                    TotalPrice = oi.TotalPrice
                }).ToList()
            }).ToList();

            return Ok(response);
        }

        [HttpGet("orders/pending")]
        public async Task<IActionResult> GetPendingOrders()
        {
            var orders = await _context.Orders
                .Include(o => o.Customer)
                .Include(o => o.OrderItems)
                .ThenInclude(oi => oi.MenuItem)
                .Where(o => o.Status == OrderStatus.Pending || o.Status == OrderStatus.Confirmed)
                .OrderBy(o => o.CreatedAt)
                .ToListAsync();

            var response = orders.Select(order => new ChefOrderResponse
            {
                Id = order.Id,
                CustomerId = order.CustomerId,
                CustomerName = $"{order.Customer.FirstName} {order.Customer.LastName}",
                CustomerPhone = order.Customer.PhoneNumber ?? string.Empty,
                DeliveryAddress = order.DeliveryAddress,
                DeliveryInstructions = order.DeliveryInstructions,
                Subtotal = order.Subtotal,
                DeliveryFee = order.DeliveryFee,
                Total = order.Total,
                Status = order.Status.ToString(),
                PaymentStatus = order.PaymentStatus.ToString(),
                PaymentMethod = order.PaymentMethod.ToString(),
                CreatedAt = order.CreatedAt,
                UpdatedAt = order.UpdatedAt,
                OrderItems = order.OrderItems.Select(oi => new ChefOrderItemResponse
                {
                    Id = oi.Id,
                    MenuItemId = oi.MenuItemId,
                    MenuItemName = oi.MenuItem.Name,
                    MenuItemDescription = oi.MenuItem.Description,
                    Quantity = oi.Quantity,
                    UnitPrice = oi.UnitPrice,
                    TotalPrice = oi.TotalPrice
                }).ToList()
            }).ToList();

            return Ok(response);
        }

        [HttpPost("orders/{id}/status")]
        public async Task<IActionResult> UpdateOrderStatus(int id, [FromBody] UpdateOrderStatusRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            var order = await _context.Orders
                .Include(o => o.Customer)
                .FirstOrDefaultAsync(o => o.Id == id);

            if (order == null)
            {
                return NotFound(new { message = "Order not found" });
            }

            // Validate status transition
            var newStatus = request.Status.ToLower();
            if (newStatus == "preparing" && order.Status != OrderStatus.Pending && order.Status != OrderStatus.Confirmed)
            {
                return BadRequest(new { message = "Order must be pending or confirmed to mark as preparing" });
            }

            if (newStatus == "ready" && order.Status != OrderStatus.Preparing)
            {
                return BadRequest(new { message = "Order must be preparing to mark as ready" });
            }

            // Update order status
            var oldStatus = order.Status;
            order.Status = newStatus switch
            {
                "preparing" => OrderStatus.Preparing,
                "ready" => OrderStatus.Ready,
                _ => throw new ArgumentException("Invalid status")
            };

            order.UpdatedAt = DateTime.UtcNow;

            if (order.Status == OrderStatus.Ready)
            {
                order.ConfirmedAt = DateTime.UtcNow;
            }

            await _context.SaveChangesAsync();

            // Send real-time update
            await _hubContext.Clients.Group($"Order_{order.Id}").SendAsync("OrderStatusUpdated", new
            {
                OrderId = order.Id,
                Status = order.Status.ToString(),
                Timestamp = DateTime.UtcNow
            });

            // Notify drivers about ready orders
            if (order.Status == OrderStatus.Ready)
            {
                // Notify drivers that a new order is ready for pickup
                await _hubContext.Clients.All.SendAsync("NewReadyOrder", new
                {
                    OrderId = order.Id,
                    CustomerName = $"{order.Customer.FirstName} {order.Customer.LastName}",
                    DeliveryAddress = order.DeliveryAddress,
                    Total = order.Total,
                    CustomerLatitude = order.CustomerLatitude,
                    CustomerLongitude = order.CustomerLongitude,
                    Subtotal = order.Subtotal,
                    DeliveryFee = order.DeliveryFee,
                    Timestamp = DateTime.UtcNow
                });

                // Send push notification to drivers
                await _pushNotificationService.SendOrderReadyNotificationAsync(
                    "drivers", // In a real app, this would be driver user IDs
                    order.Id,
                    $"{order.Customer.FirstName} {order.Customer.LastName}",
                    order.DeliveryAddress
                );
            }

            // Send push notification to customer
            var statusMessage = order.Status switch
            {
                OrderStatus.Preparing => "Your order is being prepared",
                OrderStatus.Ready => "Your order is ready for delivery",
                _ => "Your order status has been updated"
            };

            await _pushNotificationService.SendOrderStatusNotificationAsync(
                order.CustomerId,
                order.Id,
                order.Status.ToString(),
                statusMessage
            );

            var response = new OrderStatusUpdateResponse
            {
                OrderId = order.Id,
                Status = order.Status.ToString(),
                UpdatedAt = order.UpdatedAt.Value,
                Message = $"Order status updated from {oldStatus} to {order.Status}"
            };

            return Ok(response);
        }

        [HttpGet("orders/{id}")]
        public async Task<IActionResult> GetOrder(int id)
        {
            var order = await _context.Orders
                .Include(o => o.Customer)
                .Include(o => o.OrderItems)
                .ThenInclude(oi => oi.MenuItem)
                .FirstOrDefaultAsync(o => o.Id == id);

            if (order == null)
            {
                return NotFound();
            }

            var response = new ChefOrderResponse
            {
                Id = order.Id,
                CustomerId = order.CustomerId,
                CustomerName = $"{order.Customer.FirstName} {order.Customer.LastName}",
                CustomerPhone = order.Customer.PhoneNumber ?? string.Empty,
                DeliveryAddress = order.DeliveryAddress,
                DeliveryInstructions = order.DeliveryInstructions,
                Subtotal = order.Subtotal,
                DeliveryFee = order.DeliveryFee,
                Total = order.Total,
                Status = order.Status.ToString(),
                PaymentStatus = order.PaymentStatus.ToString(),
                PaymentMethod = order.PaymentMethod.ToString(),
                CreatedAt = order.CreatedAt,
                UpdatedAt = order.UpdatedAt,
                OrderItems = order.OrderItems.Select(oi => new ChefOrderItemResponse
                {
                    Id = oi.Id,
                    MenuItemId = oi.MenuItemId,
                    MenuItemName = oi.MenuItem.Name,
                    MenuItemDescription = oi.MenuItem.Description,
                    Quantity = oi.Quantity,
                    UnitPrice = oi.UnitPrice,
                    TotalPrice = oi.TotalPrice
                }).ToList()
            };

            return Ok(response);
        }
    }
}
