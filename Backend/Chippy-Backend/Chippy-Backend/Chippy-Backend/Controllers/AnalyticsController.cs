using Chippy_Backend.Data;
using Chippy_Backend.DTOs.Analytics;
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
    public class AnalyticsController : ControllerBase
    {
        private readonly AppDbContext _context;
        private readonly UserManager<ApplicationUser> _userManager;

        public AnalyticsController(AppDbContext context, UserManager<ApplicationUser> userManager)
        {
            _context = context;
            _userManager = userManager;
        }

        [HttpGet("orders")]
        public async Task<IActionResult> GetOrderAnalytics([FromQuery] DateTime? startDate, [FromQuery] DateTime? endDate)
        {
            var start = startDate ?? DateTime.UtcNow.AddDays(-30);
            var end = endDate ?? DateTime.UtcNow;

            var orders = await _context.Orders
                .Include(o => o.OrderItems)
                .ThenInclude(oi => oi.MenuItem)
                .Include(o => o.Customer)
                .Include(o => o.Driver)
                .Where(o => o.CreatedAt >= start && o.CreatedAt <= end)
                .ToListAsync();

            // Calculate stats
            var stats = new OrderStats
            {
                TotalOrders = orders.Count,
                CompletedOrders = orders.Count(o => o.Status == OrderStatus.Delivered),
                CancelledOrders = orders.Count(o => o.Status == OrderStatus.Cancelled),
                PendingOrders = orders.Count(o => o.Status != OrderStatus.Delivered && o.Status != OrderStatus.Cancelled),
                TotalRevenue = orders.Where(o => o.Status == OrderStatus.Delivered).Sum(o => o.Total),
                TotalItemsOrdered = orders.Sum(o => o.OrderItems.Sum(oi => oi.Quantity))
            };

            stats.AverageOrderValue = stats.TotalOrders > 0 ? stats.TotalRevenue / stats.TotalOrders : 0;

            // Calculate average delivery time
            var deliveredOrders = orders.Where(o => o.Status == OrderStatus.Delivered && o.DeliveredAt.HasValue).ToList();
            if (deliveredOrders.Any())
            {
                stats.AverageDeliveryTimeMinutes = (decimal)deliveredOrders.Average(o => (o.DeliveredAt!.Value - o.CreatedAt).TotalMinutes);
            }

            // Calculate trends (daily)
            var trends = orders
                .GroupBy(o => o.CreatedAt.Date)
                .Select(g => new OrderTrend
                {
                    Date = g.Key,
                    OrderCount = g.Count(),
                    Revenue = g.Where(o => o.Status == OrderStatus.Delivered).Sum(o => o.Total)
                })
                .OrderBy(t => t.Date)
                .ToList();

            // Get popular items
            var popularItems = orders
                .SelectMany(o => o.OrderItems)
                .GroupBy(oi => new { oi.MenuItemId, oi.MenuItem.Name })
                .Select(g => new PopularItem
                {
                    MenuItemId = g.Key.MenuItemId,
                    Name = g.Key.Name,
                    OrderCount = g.Count(),
                    TotalQuantity = g.Sum(oi => oi.Quantity),
                    TotalRevenue = g.Sum(oi => oi.TotalPrice)
                })
                .OrderByDescending(pi => pi.TotalQuantity)
                .Take(10)
                .ToList();

            // Get recent orders
            var recentOrders = orders
                .OrderByDescending(o => o.CreatedAt)
                .Take(20)
                .Select(o => new OrderHistoryResponse
                {
                    Id = o.Id,
                    Status = o.Status.ToString(),
                    PaymentStatus = o.PaymentStatus.ToString(),
                    PaymentMethod = o.PaymentMethod.ToString(),
                    Total = o.Total,
                    DeliveryAddress = o.DeliveryAddress,
                    DriverName = o.Driver != null ? $"{o.Driver.FirstName} {o.Driver.LastName}" : null,
                    CreatedAt = o.CreatedAt,
                    ConfirmedAt = o.ConfirmedAt,
                    DeliveredAt = o.DeliveredAt,
                    ItemCount = o.OrderItems.Sum(oi => oi.Quantity),
                    Items = o.OrderItems.Select(oi => new OrderItemHistory
                    {
                        Name = oi.MenuItem.Name,
                        Quantity = oi.Quantity,
                        UnitPrice = oi.UnitPrice,
                        TotalPrice = oi.TotalPrice
                    }).ToList()
                })
                .ToList();

            var response = new OrderAnalyticsResponse
            {
                Stats = stats,
                Trends = trends,
                PopularItems = popularItems,
                RecentOrders = recentOrders
            };

            return Ok(response);
        }

        [HttpGet("customers/{customerId}/summary")]
        public async Task<IActionResult> GetCustomerOrderSummary(string customerId)
        {
            var orders = await _context.Orders
                .Include(o => o.OrderItems)
                .ThenInclude(oi => oi.MenuItem)
                .Where(o => o.CustomerId == customerId)
                .OrderByDescending(o => o.CreatedAt)
                .ToListAsync();

            if (!orders.Any())
            {
                return NotFound(new { message = "No orders found for this customer" });
            }

            var summary = new CustomerOrderSummary
            {
                TotalOrders = orders.Count,
                TotalSpent = orders.Where(o => o.Status == OrderStatus.Delivered).Sum(o => o.Total),
                FirstOrderDate = orders.Min(o => o.CreatedAt),
                LastOrderDate = orders.Max(o => o.CreatedAt),
                OrderHistory = orders.Select(o => new OrderHistoryResponse
                {
                    Id = o.Id,
                    Status = o.Status.ToString(),
                    PaymentStatus = o.PaymentStatus.ToString(),
                    PaymentMethod = o.PaymentMethod.ToString(),
                    Total = o.Total,
                    DeliveryAddress = o.DeliveryAddress,
                    CreatedAt = o.CreatedAt,
                    ConfirmedAt = o.ConfirmedAt,
                    DeliveredAt = o.DeliveredAt,
                    ItemCount = o.OrderItems.Sum(oi => oi.Quantity),
                    Items = o.OrderItems.Select(oi => new OrderItemHistory
                    {
                        Name = oi.MenuItem.Name,
                        Quantity = oi.Quantity,
                        UnitPrice = oi.UnitPrice,
                        TotalPrice = oi.TotalPrice
                    }).ToList()
                }).ToList()
            };

            summary.AverageOrderValue = summary.TotalOrders > 0 ? summary.TotalSpent / summary.TotalOrders : 0;

            return Ok(summary);
        }

        [HttpGet("drivers")]
        public async Task<IActionResult> GetDriverPerformance()
        {
            var drivers = await _userManager.GetUsersInRoleAsync(Roles.DeliveryDriver);

            var driverPerformance = new List<DriverPerformanceResponse>();

            foreach (var driver in drivers)
            {
                var deliveries = await _context.Orders
                    .Include(o => o.Customer)
                    .Where(o => o.DriverId == driver.Id && o.Status == OrderStatus.Delivered)
                    .ToListAsync();

                if (deliveries.Any())
                {
                    var performance = new DriverPerformanceResponse
                    {
                        DriverId = driver.Id,
                        DriverName = $"{driver.FirstName} {driver.LastName}",
                        TotalDeliveries = deliveries.Count,
                        TotalDistanceKm = deliveries.Where(d => d.EstimatedDistanceKm.HasValue).Sum(d => d.EstimatedDistanceKm!.Value),
                        TotalEarnings = deliveries.Sum(d => d.DeliveryFee), // Assuming drivers earn delivery fees
                        LastDeliveryDate = deliveries.Max(d => d.DeliveredAt!.Value),
                        RecentDeliveries = deliveries
                            .OrderByDescending(d => d.DeliveredAt)
                            .Take(10)
                            .Select(d => new DeliveryHistory
                            {
                                OrderId = d.Id,
                                CustomerName = $"{d.Customer.FirstName} {d.Customer.LastName}",
                                DeliveryAddress = d.DeliveryAddress,
                                DistanceKm = d.EstimatedDistanceKm ?? 0,
                                DeliveryTimeMinutes = d.DeliveredAt.HasValue ? (int)(d.DeliveredAt.Value - d.CreatedAt).TotalMinutes : 0,
                                DeliveredAt = d.DeliveredAt!.Value
                            })
                            .ToList()
                    };

                    if (deliveries.Any(d => d.DeliveredAt.HasValue))
                    {
                        performance.AverageDeliveryTimeMinutes = (decimal)deliveries
                            .Where(d => d.DeliveredAt.HasValue)
                            .Average(d => (d.DeliveredAt!.Value - d.CreatedAt).TotalMinutes);
                    }

                    driverPerformance.Add(performance);
                }
            }

            return Ok(driverPerformance.OrderByDescending(dp => dp.TotalDeliveries));
        }

        [HttpGet("orders/{orderId}/history")]
        public async Task<IActionResult> GetOrderHistory(int orderId)
        {
            var order = await _context.Orders
                .Include(o => o.OrderItems)
                .ThenInclude(oi => oi.MenuItem)
                .Include(o => o.Customer)
                .Include(o => o.Driver)
                .FirstOrDefaultAsync(o => o.Id == orderId);

            if (order == null)
            {
                return NotFound(new { message = "Order not found" });
            }

            var history = new OrderHistoryResponse
            {
                Id = order.Id,
                Status = order.Status.ToString(),
                PaymentStatus = order.PaymentStatus.ToString(),
                PaymentMethod = order.PaymentMethod.ToString(),
                Total = order.Total,
                DeliveryAddress = order.DeliveryAddress,
                DriverName = order.Driver != null ? $"{order.Driver.FirstName} {order.Driver.LastName}" : null,
                CreatedAt = order.CreatedAt,
                ConfirmedAt = order.ConfirmedAt,
                DeliveredAt = order.DeliveredAt,
                ItemCount = order.OrderItems.Sum(oi => oi.Quantity),
                Items = order.OrderItems.Select(oi => new OrderItemHistory
                {
                    Name = oi.MenuItem.Name,
                    Quantity = oi.Quantity,
                    UnitPrice = oi.UnitPrice,
                    TotalPrice = oi.TotalPrice
                }).ToList()
            };

            return Ok(history);
        }
    }
}
