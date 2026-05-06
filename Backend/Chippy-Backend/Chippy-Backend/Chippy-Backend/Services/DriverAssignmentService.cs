using Chippy_Backend.Data;
using Chippy_Backend.Models;
using Microsoft.EntityFrameworkCore;

namespace Chippy_Backend.Services
{
    public interface IDriverAssignmentService
    {
        Task<string?> AssignDriverToOrderAsync(int orderId);
        Task<bool> IsDriverAvailableAsync(string driverId);
        Task<List<string>> GetAvailableDriversAsync();
        Task<decimal> CalculateDistanceAsync(decimal lat1, decimal lng1, decimal lat2, decimal lng2);
    }

    public class DriverAssignmentService : IDriverAssignmentService
    {
        private readonly AppDbContext _context;
        private readonly ILogger<DriverAssignmentService> _logger;

        public DriverAssignmentService(AppDbContext context, ILogger<DriverAssignmentService> logger)
        {
            _context = context;
            _logger = logger;
        }

        public async Task<string?> AssignDriverToOrderAsync(int orderId)
        {
            try
            {
                var order = await _context.Orders
                    .FirstOrDefaultAsync(o => o.Id == orderId);

                if (order == null)
                {
                    _logger.LogWarning($"Order {orderId} not found for driver assignment");
                    return null;
                }

                if (order.DriverId != null)
                {
                    _logger.LogInformation($"Order {orderId} already has a driver assigned");
                    return order.DriverId;
                }

                // Get available drivers
                var availableDrivers = await GetAvailableDriversAsync();
                
                if (!availableDrivers.Any())
                {
                    _logger.LogWarning($"No available drivers found for order {orderId}");
                    return null;
                }

                // Find the closest available driver
                string? assignedDriverId = null;
                decimal minDistance = decimal.MaxValue;

                foreach (var driverId in availableDrivers)
                {
                    var driver = await _context.Users.FindAsync(driverId);
                    if (driver == null) continue;

                    // Get driver's last known location from their recent orders
                    var driverLocation = await GetDriverLastLocationAsync(driverId);
                    
                    if (driverLocation.HasValue)
                    {
                        var distance = CalculateDistanceAsync(
                            driverLocation.Value.Latitude,
                            driverLocation.Value.Longitude,
                            order.CustomerLatitude ?? 0,
                            order.CustomerLongitude ?? 0
                        ).Result;

                        if (distance < minDistance)
                        {
                            minDistance = distance;
                            assignedDriverId = driverId;
                        }
                    }
                }

                // If no driver with location found, assign the first available driver
                if (assignedDriverId == null && availableDrivers.Any())
                {
                    assignedDriverId = availableDrivers.First();
                }

                if (assignedDriverId != null)
                {
                    // Assign driver to order
                    order.DriverId = assignedDriverId;
                    order.UpdatedAt = DateTime.UtcNow;
                    await _context.SaveChangesAsync();

                    _logger.LogInformation($"Assigned driver {assignedDriverId} to order {orderId}");
                }

                return assignedDriverId;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Error assigning driver to order {orderId}");
                return null;
            }
        }

        public async Task<bool> IsDriverAvailableAsync(string driverId)
        {
            try
            {
                // Check if driver has any active orders (not delivered or cancelled)
                var activeOrders = await _context.Orders
                    .Where(o => o.DriverId == driverId && 
                               o.Status != OrderStatus.Delivered && 
                               o.Status != OrderStatus.Cancelled)
                    .CountAsync();

                return activeOrders == 0;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Error checking driver availability for {driverId}");
                return false;
            }
        }

        public async Task<List<string>> GetAvailableDriversAsync()
        {
            try
            {
                // Get all drivers
                var drivers = await _context.Users
                    .Where(u => _context.UserRoles.Any(ur => ur.UserId == u.Id && 
                        _context.Roles.Any(r => r.Id == ur.RoleId && r.Name == Roles.DeliveryDriver)))
                    .Select(u => u.Id)
                    .ToListAsync();

                var availableDrivers = new List<string>();

                foreach (var driverId in drivers)
                {
                    if (await IsDriverAvailableAsync(driverId))
                    {
                        availableDrivers.Add(driverId);
                    }
                }

                return availableDrivers;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error getting available drivers");
                return new List<string>();
            }
        }

        public async Task<decimal> CalculateDistanceAsync(decimal lat1, decimal lng1, decimal lat2, decimal lng2)
        {
            // Haversine formula to calculate distance between two points
            const decimal earthRadius = 6371; // Earth's radius in kilometers

            var dLat = ToRadians(lat2 - lat1);
            var dLng = ToRadians(lng2 - lng1);

            var a = Math.Sin((double)(dLat / 2)) * Math.Sin((double)(dLat / 2)) +
                    Math.Cos((double)ToRadians(lat1)) * Math.Cos((double)ToRadians(lat2)) *
                    Math.Sin((double)(dLng / 2)) * Math.Sin((double)(dLng / 2));

            var c = 2 * Math.Atan2(Math.Sqrt(a), Math.Sqrt(1 - a));
            var distance = earthRadius * (decimal)c;

            return (decimal)distance;
        }

        private decimal ToRadians(decimal degrees)
        {
            return degrees * (decimal)(Math.PI / 180);
        }

        private async Task<(decimal Latitude, decimal Longitude)?> GetDriverLastLocationAsync(string driverId)
        {
            try
            {
                // Get driver's last known location from their most recent order
                var lastOrder = await _context.Orders
                    .Where(o => o.DriverId == driverId && 
                               o.DriverLatitude.HasValue && 
                               o.DriverLongitude.HasValue)
                    .OrderByDescending(o => o.UpdatedAt)
                    .FirstOrDefaultAsync();

                if (lastOrder != null)
                {
                    return (lastOrder.DriverLatitude.Value, lastOrder.DriverLongitude.Value);
                }

                return null;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Error getting last location for driver {driverId}");
                return null;
            }
        }
    }
}
