using Chippy_Backend.Data;
using Chippy_Backend.DTOs.Driver;
using Chippy_Backend.DTOs.Address;
using Chippy_Backend.DTOs.Delivery;
using Chippy_Backend.Models;
using Chippy_Backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.SignalR;
using Microsoft.EntityFrameworkCore;

namespace Chippy_Backend.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    [Authorize(Roles = Roles.DeliveryDriver)]
    public class DriverController : ControllerBase
    {
        private readonly AppDbContext _context;
        private readonly UserManager<ApplicationUser> _userManager;
        private readonly IHubContext<Hubs.DeliveryHub> _hubContext;
        private readonly IMapboxService _mapboxService;
        private readonly ILogger<DriverController> _logger;

        public DriverController(AppDbContext context, UserManager<ApplicationUser> userManager, IHubContext<Hubs.DeliveryHub> hubContext, IMapboxService mapboxService, ILogger<DriverController> logger)
        {
            _context = context;
            _userManager = userManager;
            _hubContext = hubContext;
            _mapboxService = mapboxService;
            _logger = logger;
        }

        [HttpGet("orders/ready")]
        public async Task<IActionResult> GetReadyOrders()
        {
            var orders = await _context.Orders
                .Include(o => o.Customer)
                .Include(o => o.OrderItems)
                .ThenInclude(oi => oi.MenuItem)
                .Where(o => o.Status == OrderStatus.Ready && o.DriverId == null)
                .OrderBy(o => o.CreatedAt)
                .ToListAsync();

            var response = orders.Select(order => new DriverOrderResponse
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
                CustomerLatitude = order.CustomerLatitude,
                CustomerLongitude = order.CustomerLongitude,
                EstimatedDeliveryTimeMinutes = order.EstimatedDeliveryTimeMinutes,
                EstimatedDistanceKm = order.EstimatedDistanceKm,
                CreatedAt = order.CreatedAt,
                UpdatedAt = order.UpdatedAt,
                OrderItems = order.OrderItems.Select(oi => new DriverOrderItemResponse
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

        [HttpGet("orders/my-orders")]
        public async Task<IActionResult> GetMyOrders()
        {
            var userId = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var orders = await _context.Orders
                .Include(o => o.Customer)
                .Include(o => o.OrderItems)
                .ThenInclude(oi => oi.MenuItem)
                .Where(o => o.DriverId == userId && 
                           (o.Status == OrderStatus.OutForDelivery || o.Status == OrderStatus.Delivered))
                .OrderByDescending(o => o.CreatedAt)
                .ToListAsync();

            var response = orders.Select(order => new DriverOrderResponse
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
                CustomerLatitude = order.CustomerLatitude,
                CustomerLongitude = order.CustomerLongitude,
                DriverLatitude = order.DriverLatitude,
                DriverLongitude = order.DriverLongitude,
                EstimatedDeliveryTimeMinutes = order.EstimatedDeliveryTimeMinutes,
                EstimatedDistanceKm = order.EstimatedDistanceKm,
                CreatedAt = order.CreatedAt,
                UpdatedAt = order.UpdatedAt,
                ConfirmedAt = order.ConfirmedAt,
                DeliveredAt = order.DeliveredAt,
                OrderItems = order.OrderItems.Select(oi => new DriverOrderItemResponse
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

        [HttpPost("orders/accept")]
        public async Task<IActionResult> AcceptOrder([FromBody] AcceptOrderRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            var userId = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var order = await _context.Orders
                .Include(o => o.Customer)
                .FirstOrDefaultAsync(o => o.Id == request.OrderId);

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

            // Calculate initial route from driver's current location to customer
            var routeInfo = new RouteResponse();
            if (request.DriverLatitude.HasValue && request.DriverLongitude.HasValue &&
                order.CustomerLatitude.HasValue && order.CustomerLongitude.HasValue)
            {
                try
                {
                    _logger.LogInformation($"Calculating route for order {order.Id}: Driver({request.DriverLatitude.Value}, {request.DriverLongitude.Value}) -> Customer({order.CustomerLatitude.Value}, {order.CustomerLongitude.Value})");
                    
                    routeInfo = await _mapboxService.GetRouteAsync(
                        request.DriverLatitude.Value,
                        request.DriverLongitude.Value,
                        order.CustomerLatitude.Value,
                        order.CustomerLongitude.Value
                    );
                    
                    _logger.LogInformation($"Route calculation successful for order {order.Id}: Distance={routeInfo.DistanceKm}km, Duration={routeInfo.DurationMinutes}min");
                }
                catch (Exception ex)
                {
                    _logger.LogError(ex, $"Route calculation failed for order {order.Id}");
                    routeInfo = new RouteResponse 
                    { 
                        DistanceKm = 0, 
                        DurationMinutes = 0, 
                        RouteGeometry = "" 
                    };
                }
            }
            else
            {
                _logger.LogWarning($"Missing coordinates for route calculation. Order {order.Id}: Driver lat/lng={request.DriverLatitude}/{request.DriverLongitude}, Customer lat/lng={order.CustomerLatitude}/{order.CustomerLongitude}");
            }

            // Assign order to driver
            order.DriverId = userId;
            order.Status = OrderStatus.OutForDelivery;
            order.DriverLatitude = request.DriverLatitude;
            order.DriverLongitude = request.DriverLongitude;
            order.EstimatedDeliveryTimeMinutes = routeInfo.DurationMinutes;
            order.EstimatedDistanceKm = routeInfo.DistanceKm;
            order.UpdatedAt = DateTime.UtcNow;

            await _context.SaveChangesAsync();

            // Send real-time update with route information
            await _hubContext.Clients.Group($"Order_{order.Id}").SendAsync("OrderStatusUpdated", new
            {
                OrderId = order.Id,
                Status = order.Status.ToString(),
                DriverId = userId,
                DriverLatitude = request.DriverLatitude,
                DriverLongitude = request.DriverLongitude,
                EstimatedDeliveryTimeMinutes = order.EstimatedDeliveryTimeMinutes,
                EstimatedDistanceKm = order.EstimatedDistanceKm,
                RouteGeometry = routeInfo.RouteGeometry,
                Timestamp = DateTime.UtcNow
            });

            return Ok(new { 
                message = "Order accepted successfully", 
                orderId = order.Id,
                estimatedDeliveryTimeMinutes = order.EstimatedDeliveryTimeMinutes,
                estimatedDistanceKm = order.EstimatedDistanceKm,
                routeGeometry = routeInfo.RouteGeometry
            });
        }

        [HttpPost("orders/accept-multiple")]
        public async Task<IActionResult> AcceptMultipleOrders([FromBody] AcceptMultipleOrdersRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            var userId = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var orders = await _context.Orders
                .Where(o => request.OrderIds.Contains(o.Id) && o.Status == OrderStatus.Ready && o.DriverId == null)
                .ToListAsync();

            if (!orders.Any())
            {
                return BadRequest(new { message = "No available orders found" });
            }

            var acceptedOrders = new List<int>();

            foreach (var order in orders)
            {
                order.DriverId = userId;
                order.Status = OrderStatus.OutForDelivery;
                order.UpdatedAt = DateTime.UtcNow;
                acceptedOrders.Add(order.Id);

                // Send real-time update for each order
                await _hubContext.Clients.Group($"Order_{order.Id}").SendAsync("OrderStatusUpdated", new
                {
                    OrderId = order.Id,
                    Status = order.Status.ToString(),
                    DriverId = userId,
                    Timestamp = DateTime.UtcNow
                });
            }

            await _context.SaveChangesAsync();

            return Ok(new { 
                message = $"Successfully accepted {acceptedOrders.Count} orders", 
                acceptedOrderIds = acceptedOrders 
            });
        }

        [HttpPost("orders/{id}/location")]
        public async Task<IActionResult> UpdateLocation(int id, [FromBody] UpdateDriverLocationRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            var userId = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var order = await _context.Orders
                .FirstOrDefaultAsync(o => o.Id == id && o.DriverId == userId);

            if (order == null)
            {
                return NotFound(new { message = "Order not found or not assigned to you" });
            }

            if (order.Status != OrderStatus.OutForDelivery)
            {
                return BadRequest(new { message = "Order is not out for delivery" });
            }

            // Recalculate route and ETA from driver's new location to customer
            var updatedETA = order.EstimatedDeliveryTimeMinutes;
            var updatedDistance = order.EstimatedDistanceKm;
            var routeGeometry = "";

            if (order.CustomerLatitude.HasValue && order.CustomerLongitude.HasValue)
            {
                try
                {
                    var routeInfo = await _mapboxService.GetRouteAsync(
                        request.Latitude,
                        request.Longitude,
                        order.CustomerLatitude.Value,
                        order.CustomerLongitude.Value
                    );

                    updatedETA = routeInfo.DurationMinutes;
                    updatedDistance = routeInfo.DistanceKm;
                    routeGeometry = routeInfo.RouteGeometry;

                    // Update order with new estimated values
                    order.EstimatedDeliveryTimeMinutes = updatedETA;
                    order.EstimatedDistanceKm = updatedDistance;
                }
                catch (Exception ex)
                {
                    _logger.LogError(ex, $"ETA recalculation failed for order {order.Id}");
                    // Continue without updating ETA if calculation fails
                }
            }

            // Update driver location
            order.DriverLatitude = request.Latitude;
            order.DriverLongitude = request.Longitude;
            order.UpdatedAt = DateTime.UtcNow;

            await _context.SaveChangesAsync();

            // Send real-time location update with ETA
            await _hubContext.Clients.Group($"Order_{order.Id}").SendAsync("DriverLocationUpdated", new
            {
                OrderId = order.Id,
                Latitude = request.Latitude,
                Longitude = request.Longitude,
                EstimatedDeliveryTimeMinutes = updatedETA,
                EstimatedDistanceKm = updatedDistance,
                RouteGeometry = routeGeometry,
                Timestamp = DateTime.UtcNow
            });

            var response = new DriverLocationResponse
            {
                OrderId = order.Id,
                Latitude = request.Latitude,
                Longitude = request.Longitude,
                Timestamp = DateTime.UtcNow,
                EstimatedDeliveryTimeMinutes = updatedETA,
                EstimatedDistanceKm = updatedDistance,
                RouteGeometry = routeGeometry
            };

            return Ok(response);
        }

        [HttpPost("orders/{id}/recalculate-route")]
        public async Task<IActionResult> RecalculateRoute(int id)
        {
            var userId = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var order = await _context.Orders
                .FirstOrDefaultAsync(o => o.Id == id && o.DriverId == userId);

            if (order == null)
            {
                return NotFound(new { message = "Order not found or not assigned to you" });
            }

            if (!order.DriverLatitude.HasValue || !order.DriverLongitude.HasValue ||
                !order.CustomerLatitude.HasValue || !order.CustomerLongitude.HasValue)
            {
                return BadRequest(new { message = "Missing coordinates for route calculation" });
            }

            try
            {
                var routeInfo = await _mapboxService.GetRouteAsync(
                    order.DriverLatitude.Value,
                    order.DriverLongitude.Value,
                    order.CustomerLatitude.Value,
                    order.CustomerLongitude.Value
                );

                // Update order with new route info
                order.EstimatedDeliveryTimeMinutes = routeInfo.DurationMinutes;
                order.EstimatedDistanceKm = routeInfo.DistanceKm;
                order.UpdatedAt = DateTime.UtcNow;

                await _context.SaveChangesAsync();

                return Ok(new
                {
                    message = "Route recalculated successfully",
                    orderId = order.Id,
                    estimatedDeliveryTimeMinutes = order.EstimatedDeliveryTimeMinutes,
                    estimatedDistanceKm = order.EstimatedDistanceKm,
                    routeGeometry = routeInfo.RouteGeometry
                });
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Route recalculation failed for order {order.Id}");
                return StatusCode(500, new
                {
                    message = "Route recalculation failed",
                    error = ex.Message
                });
            }
        }

        [HttpGet("test-city-route")]
        public async Task<IActionResult> TestCityRoute()
        {
            try
            {
                // Test with Johannesburg city coordinates (should always work)
                var johannesburgStart = -26.2041m; // Sandton City
                var johannesburgStartLng = 28.0473m;
                var johannesburgEnd = -26.2041m; // O.R. Tambo Airport  
                var johannesburgEndLng = 28.1232m;

                _logger.LogInformation($"Testing HERE Maps with Johannesburg coordinates: Sandton to Airport");

                var routeInfo = await _mapboxService.GetRouteAsync(
                    johannesburgStart,
                    johannesburgStartLng,
                    johannesburgEnd,
                    johannesburgEndLng
                );

                return Ok(new
                {
                    success = true,
                    message = "Johannesburg route test successful",
                    route = routeInfo,
                    coordinates = new
                    {
                        start = new { lat = johannesburgStart, lng = johannesburgStartLng },
                        end = new { lat = johannesburgEnd, lng = johannesburgEndLng }
                    }
                });
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Johannesburg route test failed");
                return StatusCode(500, new
                {
                    success = false,
                    error = ex.Message,
                    message = "Johannesburg route test failed - This indicates a HERE Maps configuration issue"
                });
            }
        }

        [HttpGet("debug-order/{id}")]
        public async Task<IActionResult> DebugOrder(int id)
        {
            var order = await _context.Orders
                .Include(o => o.Customer)
                .FirstOrDefaultAsync(o => o.Id == id);

            if (order == null)
            {
                return NotFound(new { message = "Order not found" });
            }

            return Ok(new
            {
                orderId = order.Id,
                status = order.Status.ToString(),
                driverId = order.DriverId,
                driverLatitude = order.DriverLatitude,
                driverLongitude = order.DriverLongitude,
                customerLatitude = order.CustomerLatitude,
                customerLongitude = order.CustomerLongitude,
                estimatedDeliveryTimeMinutes = order.EstimatedDeliveryTimeMinutes,
                estimatedDistanceKm = order.EstimatedDistanceKm,
                deliveryAddress = order.DeliveryAddress,
                customer = new
                {
                    name = $"{order.Customer.FirstName} {order.Customer.LastName}",
                    phone = order.Customer.PhoneNumber
                }
            });
        }

        [HttpPost("test-route")]
        public async Task<IActionResult> TestRouteCalculation([FromBody] TestRouteRequest request)
        {
            try
            {
                _logger.LogInformation($"Testing route calculation: From ({request.StartLat}, {request.StartLng}) to ({request.EndLat}, {request.EndLng})");
                
                var routeInfo = await _mapboxService.GetRouteAsync(
                    request.StartLat,
                    request.StartLng,
                    request.EndLat,
                    request.EndLng
                );

                return Ok(new
                {
                    success = true,
                    route = routeInfo,
                    coordinates = new
                    {
                        start = new { lat = request.StartLat, lng = request.StartLng },
                        end = new { lat = request.EndLat, lng = request.EndLng }
                    }
                });
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Route test failed");
                return StatusCode(500, new
                {
                    success = false,
                    error = ex.Message,
                    stackTrace = ex.StackTrace,
                    coordinates = new
                    {
                        start = new { lat = request.StartLat, lng = request.StartLng },
                        end = new { lat = request.EndLat, lng = request.EndLng }
                    }
                });
            }
        }

        [HttpPost("test-route-public")]
        [AllowAnonymous]
        public async Task<IActionResult> TestRouteCalculationPublic([FromBody] TestRouteRequest request)
        {
            try
            {
                _logger.LogInformation($"Testing HERE Maps route calculation (PUBLIC): From ({request.StartLat}, {request.StartLng}) to ({request.EndLat}, {request.EndLng})");
                
                var routeInfo = await _mapboxService.GetRouteAsync(
                    request.StartLat,
                    request.StartLng,
                    request.EndLat,
                    request.EndLng
                );

                return Ok(new
                {
                    success = true,
                    route = routeInfo,
                    coordinates = new
                    {
                        start = new { lat = request.StartLat, lng = request.StartLng },
                        end = new { lat = request.EndLat, lng = request.EndLng }
                    }
                });
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Public route test failed");
                return StatusCode(500, new
                {
                    success = false,
                    error = ex.Message,
                    stackTrace = ex.StackTrace,
                    coordinates = new
                    {
                        start = new { lat = request.StartLat, lng = request.StartLng },
                        end = new { lat = request.EndLat, lng = request.EndLng }
                    }
                });
            }
        }

        [HttpPost("test-route-detailed")]
        public async Task<IActionResult> TestRouteCalculationDetailed([FromBody] TestRouteRequest request)
        {
            try
            {
                _logger.LogInformation($"Testing HERE Maps route calculation: From ({request.StartLat}, {request.StartLng}) to ({request.EndLat}, {request.EndLng})");
                
                var routeInfo = await _mapboxService.GetRouteAsync(
                    request.StartLat,
                    request.StartLng,
                    request.EndLat,
                    request.EndLng
                );

                return Ok(new
                {
                    success = true,
                    route = routeInfo,
                    coordinates = new
                    {
                        start = new { lat = request.StartLat, lng = request.StartLng },
                        end = new { lat = request.EndLat, lng = request.EndLng }
                    }
                });
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Route test failed");
                return StatusCode(500, new
                {
                    success = false,
                    error = ex.Message,
                    stackTrace = ex.StackTrace,
                    coordinates = new
                    {
                        start = new { lat = request.StartLat, lng = request.StartLng },
                        end = new { lat = request.EndLat, lng = request.EndLng }
                    }
                });
            }
        }

        [HttpPost("orders/{id}/delivered")]
        public async Task<IActionResult> MarkOrderDelivered(int id, [FromBody] MarkOrderDeliveredRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            var userId = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var order = await _context.Orders
                .FirstOrDefaultAsync(o => o.Id == id && o.DriverId == userId);

            if (order == null)
            {
                return NotFound(new { message = "Order not found or not assigned to you" });
            }

            if (order.Status != OrderStatus.OutForDelivery)
            {
                return BadRequest(new { message = "Order is not out for delivery" });
            }

            // Mark order as delivered
            order.Status = OrderStatus.Delivered;
            order.DeliveredAt = DateTime.UtcNow;
            order.UpdatedAt = DateTime.UtcNow;

            // Handle payment status for cash on delivery
            if (order.PaymentMethod == PaymentMethod.CashOnDelivery)
            {
                order.PaymentStatus = PaymentStatus.Paid;
            }

            await _context.SaveChangesAsync();

            // Send real-time update
            await _hubContext.Clients.Group($"Order_{order.Id}").SendAsync("OrderStatusUpdated", new
            {
                OrderId = order.Id,
                Status = order.Status.ToString(),
                PaymentStatus = order.PaymentStatus.ToString(),
                DeliveredAt = order.DeliveredAt,
                Timestamp = DateTime.UtcNow
            });

            var response = new DriverDeliveryResponse
            {
                OrderId = order.Id,
                Status = order.Status.ToString(),
                PaymentStatus = order.PaymentStatus.ToString(),
                DeliveredAt = order.DeliveredAt.Value,
                DeliveryNotes = request.DeliveryNotes,
                Message = "Order marked as delivered successfully"
            };

            return Ok(response);
        }

        [HttpGet("orders/{id}")]
        public async Task<IActionResult> GetOrder(int id)
        {
            var userId = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var order = await _context.Orders
                .Include(o => o.Customer)
                .Include(o => o.OrderItems)
                .ThenInclude(oi => oi.MenuItem)
                .FirstOrDefaultAsync(o => o.Id == id && o.DriverId == userId);

            if (order == null)
            {
                return NotFound();
            }

            var response = new DriverOrderResponse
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
                CustomerLatitude = order.CustomerLatitude,
                CustomerLongitude = order.CustomerLongitude,
                DriverLatitude = order.DriverLatitude,
                DriverLongitude = order.DriverLongitude,
                EstimatedDeliveryTimeMinutes = order.EstimatedDeliveryTimeMinutes,
                EstimatedDistanceKm = order.EstimatedDistanceKm,
                CreatedAt = order.CreatedAt,
                UpdatedAt = order.UpdatedAt,
                ConfirmedAt = order.ConfirmedAt,
                DeliveredAt = order.DeliveredAt,
                OrderItems = order.OrderItems.Select(oi => new DriverOrderItemResponse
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

        [HttpPost("route")]
        public async Task<IActionResult> GetRoute([FromBody] TestRouteRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            try
            {
                var route = await _mapboxService.GetRouteAsync(
                    request.StartLat,
                    request.StartLng,
                    request.EndLat,
                    request.EndLng
                );

                if (route == null || string.IsNullOrWhiteSpace(route.RouteGeometry))
                {
                    return BadRequest(new { message = "No route found" });
                }

                return Ok(new
                {
                    distanceKm = route.DistanceKm,
                    durationMinutes = route.DurationMinutes,
                    routeGeometry = route.RouteGeometry
                });
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Route calculation failed");
                return StatusCode(500, new { message = "Route calculation failed", error = ex.Message });
            }
        }

        [HttpPost("route-public")]
        [AllowAnonymous]
        public async Task<IActionResult> GetRoutePublic([FromBody] TestRouteRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            try
            {
                var route = await _mapboxService.GetRouteAsync(
                    request.StartLat,
                    request.StartLng,
                    request.EndLat,
                    request.EndLng
                );

                if (route == null || string.IsNullOrWhiteSpace(route.RouteGeometry))
                {
                    return BadRequest(new { message = "No route found" });
                }

                return Ok(new
                {
                    distanceKm = route.DistanceKm,
                    durationMinutes = route.DurationMinutes,
                    routeGeometry = route.RouteGeometry
                });
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Public route calculation failed");
                return StatusCode(500, new { message = "Route calculation failed", error = ex.Message });
            }
        }
    }
}
