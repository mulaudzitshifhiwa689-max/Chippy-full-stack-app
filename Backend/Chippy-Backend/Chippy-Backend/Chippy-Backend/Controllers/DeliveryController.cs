using Chippy_Backend.Data;
using Chippy_Backend.Models;
using Chippy_Backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.SignalR;
using Microsoft.EntityFrameworkCore;
using System.Security.Claims;

namespace Chippy_Backend.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    [Authorize(Roles = Roles.DeliveryDriver)]
    public class DeliveryController : ControllerBase
    {
        private readonly AppDbContext _context;
        private readonly UserManager<ApplicationUser> _userManager;
        private readonly IHubContext<Hubs.DeliveryHub> _hubContext;
        private readonly IPushNotificationService _pushNotificationService;
        private readonly ILogger<DeliveryController> _logger;

        public DeliveryController(AppDbContext context, UserManager<ApplicationUser> userManager, 
            IHubContext<Hubs.DeliveryHub> hubContext, IPushNotificationService pushNotificationService, 
            ILogger<DeliveryController> logger)
        {
            _context = context;
            _userManager = userManager;
            _hubContext = hubContext;
            _pushNotificationService = pushNotificationService;
            _logger = logger;
        }

        [HttpGet("profile")]
        public async Task<IActionResult> GetProfile()
        {
            var userId = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var user = await _userManager.FindByIdAsync(userId);
            if (user == null)
            {
                return NotFound();
            }

            return Ok(new
            {
                user.Id,
                user.Email,
                user.FirstName,
                user.LastName,
                user.PhoneNumber,
                user.IsPhoneVerified,
                user.BirthDate,
                user.ProfileImagePath
            });
        }

        [HttpGet("orders")]
        public async Task<IActionResult> GetOrders()
        {
            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var orders = await _context.Orders
                .Include(o => o.Customer)
                .Include(o => o.OrderItems)
                .ThenInclude(oi => oi.MenuItem)
                .Where(o => o.DriverId == userId)
                .OrderByDescending(o => o.CreatedAt)
                .ToListAsync();

            var response = orders.Select(order => new
            {
                order.Id,
                CustomerName = $"{order.Customer.FirstName} {order.Customer.LastName}",
                CustomerPhone = order.Customer.PhoneNumber,
                OrderStatus = order.Status.ToString(),
                DeliveryAddress = order.DeliveryAddress,
                Total = order.Total,
                CreatedAt = order.CreatedAt,
                DeliveredAt = order.DeliveredAt,
                OrderItems = order.OrderItems.Select(oi => new
                {
                    oi.MenuItem.Name,
                    oi.Quantity,
                    oi.TotalPrice
                }).ToList()
            }).ToList();

            return Ok(response);
        }

        [HttpPost("orders/{orderId}/accept")]
        public async Task<IActionResult> AcceptOrder(int orderId)
        {
            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var order = await _context.Orders
                .Include(o => o.Customer)
                .FirstOrDefaultAsync(o => o.Id == orderId);

            if (order == null)
            {
                return NotFound(new { message = "Order not found" });
            }

            if (order.Status != OrderStatus.Ready)
            {
                return BadRequest(new { message = "Order is not ready for delivery" });
            }

            if (order.DriverId != null)
            {
                return BadRequest(new { message = "Order has already been accepted by another driver" });
            }

            order.DriverId = userId;
            order.Status = OrderStatus.OutForDelivery;
            order.UpdatedAt = DateTime.UtcNow;

            await _context.SaveChangesAsync();

            // Send real-time update
            await _hubContext.Clients.Group($"Order_{orderId}").SendAsync("OrderStatusUpdated", new
            {
                OrderId = orderId,
                Status = order.Status.ToString(),
                DriverId = userId,
                Timestamp = DateTime.UtcNow
            });

            // Send push notification to customer
            await _pushNotificationService.SendOrderStatusNotificationAsync(order.CustomerId, orderId, 
                order.Status.ToString(), "Your order is out for delivery!");

            return Ok(new { message = "Order accepted successfully", orderId = order.Id });
        }

        [HttpPost("orders/{orderId}/complete")]
        public async Task<IActionResult> CompleteOrder(int orderId, [FromBody] CompleteDeliveryRequest request)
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

            var order = await _context.Orders
                .Include(o => o.Customer)
                .FirstOrDefaultAsync(o => o.Id == orderId && o.DriverId == userId);

            if (order == null)
            {
                return NotFound(new { message = "Order not found or not assigned to you" });
            }

            if (order.Status != OrderStatus.OutForDelivery)
            {
                return BadRequest(new { message = "Order is not out for delivery" });
            }

            order.Status = OrderStatus.Delivered;
            order.DeliveredAt = DateTime.UtcNow;
            order.UpdatedAt = DateTime.UtcNow;
            order.DeliveryInstructions = request.DeliveryNotes; // Add any additional notes

            // Handle payment status for cash on delivery
            if (order.PaymentMethod == PaymentMethod.CashOnDelivery)
            {
                order.PaymentStatus = PaymentStatus.Paid;
            }

            await _context.SaveChangesAsync();

            // Send real-time update
            await _hubContext.Clients.Group($"Order_{orderId}").SendAsync("OrderStatusUpdated", new
            {
                OrderId = orderId,
                Status = order.Status.ToString(),
                PaymentStatus = order.PaymentStatus.ToString(),
                DeliveredAt = order.DeliveredAt,
                Timestamp = DateTime.UtcNow
            });

            // Send push notifications
            await _pushNotificationService.SendOrderStatusNotificationAsync(order.CustomerId, orderId, 
                order.Status.ToString(), "Your order has been delivered!");

            // Schedule review reminder (this would typically be done by a background service)
            _ = Task.Run(async () =>
            {
                await Task.Delay(TimeSpan.FromHours(1)); // Wait 1 hour then send review reminder
                await _pushNotificationService.SendReviewReminderNotificationAsync(order.CustomerId, orderId);
            });

            return Ok(new 
            { 
                message = "Order delivered successfully", 
                orderId = order.Id,
                deliveredAt = order.DeliveredAt.Value
            });
        }

        [HttpGet("status")]
        public async Task<IActionResult> GetStatus()
        {
            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var activeOrders = await _context.Orders
                .CountAsync(o => o.DriverId == userId && o.Status == OrderStatus.OutForDelivery);

            var status = activeOrders > 0 ? "busy" : "available";

            return Ok(new { 
                status = status,
                activeOrdersCount = activeOrders,
                message = $"Driver is currently {status}"
            });
        }

        [HttpPost("status")]
        public async Task<IActionResult> UpdateStatus([FromBody] UpdateDeliveryStatusRequest request)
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

            var user = await _userManager.FindByIdAsync(userId);
            if (user == null)
            {
                return NotFound(new { message = "User not found" });
            }

            // Update driver location if provided
            if (request.Latitude.HasValue && request.Longitude.HasValue)
            {
                // In a real app, you'd store this in a separate DriverLocation table
                // For now, we'll update the last order's driver location
                var lastOrder = await _context.Orders
                    .Where(o => o.DriverId == userId && o.Status == OrderStatus.OutForDelivery)
                    .OrderByDescending(o => o.UpdatedAt)
                    .FirstOrDefaultAsync();

                if (lastOrder != null)
                {
                    lastOrder.DriverLatitude = request.Latitude.Value;
                    lastOrder.DriverLongitude = request.Longitude.Value;
                    lastOrder.UpdatedAt = DateTime.UtcNow;

                    await _context.SaveChangesAsync();

                    // Send real-time location update
                    await _hubContext.Clients.Group($"Order_{lastOrder.DriverId}").SendAsync("DriverLocationUpdated", new
                    {
                        OrderId = lastOrder.Id,
                        Latitude = request.Latitude.Value,
                        Longitude = request.Longitude.Value,
                        Timestamp = DateTime.UtcNow
                    });
                }
            }

            return Ok(new 
            { 
                message = "Driver status updated successfully",
                status = request.Status ?? "active",
                location = request.Latitude.HasValue && request.Longitude.HasValue ? 
                    new { lat = request.Latitude!.Value, lng = request.Longitude!.Value } : null
            });
        }

        [HttpPost("start-location-tracking/{orderId}")]
        public async Task<IActionResult> StartLocationTracking(int orderId)
        {
            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var order = await _context.Orders
                .FirstOrDefaultAsync(o => o.Id == orderId && o.DriverId == userId);

            if (order == null)
            {
                return NotFound(new { message = "Order not found or not assigned to you" });
            }

            // Start real-time location tracking
            await _hubContext.Clients.Group($"Order_{orderId}").SendAsync("LocationTrackingStarted", new
            {
                OrderId = orderId,
                DriverId = userId,
                Timestamp = DateTime.UtcNow
            });

            return Ok(new { message = "Location tracking started", orderId = orderId });
        }

        [HttpPost("stop-location-tracking/{orderId}")]
        public async Task<IActionResult> StopLocationTracking(int orderId)
        {
            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var order = await _context.Orders
                .FirstOrDefaultAsync(o => o.Id == orderId && o.DriverId == userId);

            if (order == null)
            {
                return NotFound(new { message = "Order not found or not assigned to you" });
            }

            // Stop real-time location tracking
            await _hubContext.Clients.Group($"Order_{orderId}").SendAsync("LocationTrackingStopped", new
            {
                OrderId = orderId,
                DriverId = userId,
                Timestamp = DateTime.UtcNow
            });

            return Ok(new { message = "Location tracking stopped", orderId = orderId });
        }

        public class CompleteDeliveryRequest
        {
            public string? DeliveryNotes { get; set; }
        }

        public class UpdateDeliveryStatusRequest
        {
            public string? Status { get; set; }
            public decimal? Latitude { get; set; }
            public decimal? Longitude { get; set; }
        }
    }
}
