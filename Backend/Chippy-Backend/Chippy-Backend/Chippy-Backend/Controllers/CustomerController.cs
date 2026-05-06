using Chippy_Backend.Data;
using Chippy_Backend.DTOs.Address;
using Chippy_Backend.DTOs.Analytics;
using Chippy_Backend.DTOs.Cart;
using Chippy_Backend.DTOs.Delivery;
using Chippy_Backend.DTOs.Favourites;
using Chippy_Backend.DTOs.Menu;
using Chippy_Backend.DTOs.Orders;
using Chippy_Backend.Models;
using Chippy_Backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace Chippy_Backend.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    [Authorize(Roles = Roles.Customer)]
    public class CustomerController : ControllerBase
    {
        private readonly UserManager<ApplicationUser> _userManager;
        private readonly AppDbContext _context;
        private readonly IMapboxService _mapboxService;

        public CustomerController(UserManager<ApplicationUser> userManager, AppDbContext context, IMapboxService mapboxService)
        {
            _userManager = userManager;
            _context = context;
            _mapboxService = mapboxService;
        }

        [HttpGet("menu")]
        public async Task<IActionResult> GetMenu()
        {
            var categories = await _context.MenuCategories
                .Include(c => c.MenuItems.Where(mi => mi.Status == ItemStatus.Available))
                .Select(c => new CategoryWithItemsResponse
                {
                    Id = c.Id,
                    Name = c.Name,
                    Description = c.Description,
                    CreatedAt = c.CreatedAt,
                    UpdatedAt = c.UpdatedAt,
                    ItemCount = c.MenuItems.Count(mi => mi.Status == ItemStatus.Available),
                    Items = c.MenuItems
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
                            CategoryName = c.Name,
                            CreatedAt = mi.CreatedAt,
                            UpdatedAt = mi.UpdatedAt
                        })
                        .ToList()
                })
                .ToListAsync();

            var response = new EnhancedMenuResponse
            {
                Categories = categories
            };

            return Ok(response);
        }

        [HttpGet("cart")]
        public async Task<IActionResult> GetCart()
        {
            var userId = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var cart = await _context.Carts
                .Include(c => c.CartItems)
                .ThenInclude(ci => ci.MenuItem)
                .FirstOrDefaultAsync(c => c.UserId == userId);

            if (cart == null)
            {
                // Create empty cart if none exists
                cart = new Cart { UserId = userId };
                _context.Carts.Add(cart);
                await _context.SaveChangesAsync();
            }

            var cartItems = cart.CartItems.Select(ci => new CartItemResponse
            {
                Id = ci.Id,
                MenuItemId = ci.MenuItemId,
                MenuItemName = ci.MenuItem.Name,
                MenuItemImagePath = ci.MenuItem.ImagePath,
                UnitPrice = ci.UnitPrice,
                Quantity = ci.Quantity,
                TotalPrice = ci.UnitPrice * ci.Quantity,
                CreatedAt = ci.CreatedAt
            }).ToList();

            var subtotal = cartItems.Sum(ci => ci.TotalPrice);
            var deliveryFee = 20.00m;
            var total = subtotal + deliveryFee;

            var response = new CartResponse
            {
                CartId = cart.Id,
                Items = cartItems,
                Subtotal = subtotal,
                DeliveryFee = deliveryFee,
                Total = total,
                TotalItems = cartItems.Sum(ci => ci.Quantity),
                CreatedAt = cart.CreatedAt,
                UpdatedAt = cart.UpdatedAt
            };

            return Ok(response);
        }

        [HttpPost("cart/add")]
        public async Task<IActionResult> AddToCart([FromBody] AddToCartRequest request)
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

            // Check if menu item exists and is available
            var menuItem = await _context.MenuItems
                .FirstOrDefaultAsync(mi => mi.Id == request.MenuItemId && mi.Status == ItemStatus.Available);

            if (menuItem == null)
            {
                return BadRequest(new { message = "Menu item not found or not available" });
            }

            // Get or create cart
            var cart = await _context.Carts
                .Include(c => c.CartItems)
                .FirstOrDefaultAsync(c => c.UserId == userId);

            if (cart == null)
            {
                cart = new Cart { UserId = userId };
                _context.Carts.Add(cart);
                await _context.SaveChangesAsync();
            }

            // Check if item already exists in cart
            var existingCartItem = cart.CartItems.FirstOrDefault(ci => ci.MenuItemId == request.MenuItemId);

            if (existingCartItem != null)
            {
                // Update quantity
                existingCartItem.Quantity += request.Quantity;
                existingCartItem.TotalPrice = existingCartItem.Quantity * existingCartItem.UnitPrice;
                existingCartItem.UpdatedAt = DateTime.UtcNow;
            }
            else
            {
                // Add new item to cart
                var cartItem = new CartItem
                {
                    CartId = cart.Id,
                    MenuItemId = request.MenuItemId,
                    Quantity = request.Quantity,
                    UnitPrice = menuItem.Price,
                    TotalPrice = request.Quantity * menuItem.Price
                };
                _context.CartItems.Add(cartItem);
            }

            cart.UpdatedAt = DateTime.UtcNow;
            await _context.SaveChangesAsync();

            return Ok(new { message = "Item added to cart successfully" });
        }

        [HttpPut("cart/items/{cartItemId}")]
        public async Task<IActionResult> UpdateCartItem(int cartItemId, [FromBody] UpdateCartItemRequest request)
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

            var cartItem = await _context.CartItems
                .Include(ci => ci.Cart)
                .FirstOrDefaultAsync(ci => ci.Id == cartItemId && ci.Cart.UserId == userId);

            if (cartItem == null)
            {
                return NotFound();
            }

            cartItem.Quantity = request.Quantity;
            cartItem.TotalPrice = cartItem.Quantity * cartItem.UnitPrice;
            cartItem.UpdatedAt = DateTime.UtcNow;
            cartItem.Cart.UpdatedAt = DateTime.UtcNow;

            await _context.SaveChangesAsync();

            return Ok(new { message = "Cart item updated successfully" });
        }

        [HttpDelete("cart/items/{cartItemId}")]
        public async Task<IActionResult> RemoveFromCart(int cartItemId)
        {
            var userId = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var cartItem = await _context.CartItems
                .Include(ci => ci.Cart)
                .FirstOrDefaultAsync(ci => ci.Id == cartItemId && ci.Cart.UserId == userId);

            if (cartItem == null)
            {
                return NotFound();
            }

            _context.CartItems.Remove(cartItem);
            cartItem.Cart.UpdatedAt = DateTime.UtcNow;

            await _context.SaveChangesAsync();

            return Ok(new { message = "Item removed from cart successfully" });
        }

        [HttpDelete("cart")]
        public async Task<IActionResult> ClearCart()
        {
            var userId = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var cart = await _context.Carts
                .Include(c => c.CartItems)
                .FirstOrDefaultAsync(c => c.UserId == userId);

            if (cart == null)
            {
                return NotFound();
            }

            _context.CartItems.RemoveRange(cart.CartItems);
            cart.UpdatedAt = DateTime.UtcNow;

            await _context.SaveChangesAsync();

            return Ok(new { message = "Cart cleared successfully" });
        }

        [HttpGet("cart/summary")]
        public async Task<IActionResult> GetCartSummary()
        {
            var userId = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var cart = await _context.Carts
                .Include(c => c.CartItems)
                .FirstOrDefaultAsync(c => c.UserId == userId);

            if (cart == null)
            {
                return Ok(new CartSummaryResponse());
            }

            var subtotal = cart.CartItems.Sum(ci => ci.UnitPrice * ci.Quantity);
            var deliveryFee = 20.00m;
            var total = subtotal + deliveryFee;

            var response = new CartSummaryResponse
            {
                TotalItems = cart.CartItems.Sum(ci => ci.Quantity),
                Subtotal = subtotal,
                DeliveryFee = deliveryFee,
                Total = total
            };

            return Ok(response);
        }

        [HttpGet("favorites")]
        public async Task<IActionResult> GetFavorites()
        {
            var userId = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var favourites = await _context.Favourites
                .Include(f => f.MenuItem)
                .ThenInclude(mi => mi.Category)
                .Where(f => f.UserId == userId && f.MenuItem.Status == ItemStatus.Available)
                .Select(f => new FavouriteItemResponse
                {
                    Id = f.Id,
                    MenuItemId = f.MenuItemId,
                    MenuItemName = f.MenuItem.Name,
                    MenuItemDescription = f.MenuItem.Description,
                    MenuItemPrice = f.MenuItem.Price,
                    MenuItemImagePath = f.MenuItem.ImagePath,
                    CategoryId = f.MenuItem.CategoryId,
                    CategoryName = f.MenuItem.Category.Name,
                    AddedAt = f.CreatedAt
                })
                .OrderByDescending(f => f.AddedAt)
                .ToListAsync();

            var response = new FavouritesResponse
            {
                Items = favourites,
                TotalCount = favourites.Count
            };

            return Ok(response);
        }

        [HttpPost("favorites/add")]
        public async Task<IActionResult> AddToFavorites([FromBody] AddToFavouritesRequest request)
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

            // Check if menu item exists and is available
            var menuItem = await _context.MenuItems
                .FirstOrDefaultAsync(mi => mi.Id == request.MenuItemId && mi.Status == ItemStatus.Available);

            if (menuItem == null)
            {
                return BadRequest(new { message = "Menu item not found or not available" });
            }

            // Check if already in favourites
            var existingFavourite = await _context.Favourites
                .FirstOrDefaultAsync(f => f.UserId == userId && f.MenuItemId == request.MenuItemId);

            if (existingFavourite != null)
            {
                return BadRequest(new { message = "Item is already in your favourites" });
            }

            // Add to favourites
            var favourite = new Favourite
            {
                UserId = userId,
                MenuItemId = request.MenuItemId
            };

            _context.Favourites.Add(favourite);
            await _context.SaveChangesAsync();

            return Ok(new { message = "Item added to favourites successfully" });
        }

        [HttpPost("favorites/remove")]
        public async Task<IActionResult> RemoveFromFavorites([FromBody] RemoveFromFavouritesRequest request)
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

            var favourite = await _context.Favourites
                .FirstOrDefaultAsync(f => f.UserId == userId && f.MenuItemId == request.MenuItemId);

            if (favourite == null)
            {
                return NotFound(new { message = "Item not found in your favourites" });
            }

            _context.Favourites.Remove(favourite);
            await _context.SaveChangesAsync();

            return Ok(new { message = "Item removed from favourites successfully" });
        }

        [HttpGet("favorites/status/{menuItemId}")]
        public async Task<IActionResult> GetFavouriteStatus(int menuItemId)
        {
            var userId = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var isFavourite = await _context.Favourites
                .AnyAsync(f => f.UserId == userId && f.MenuItemId == menuItemId);

            var response = new FavouriteStatusResponse
            {
                MenuItemId = menuItemId,
                IsFavourite = isFavourite
            };

            return Ok(response);
        }

        [HttpPost("validate-address")]
        public async Task<IActionResult> ValidateAddress([FromBody] Chippy_Backend.DTOs.Address.AddressValidationRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            var validationResult = await _mapboxService.ValidateAddressAsync(request.Address);
            return Ok(validationResult);
        }

        [HttpPost("address-suggestions")]
        public async Task<IActionResult> GetAddressSuggestions([FromBody] AddressSuggestionRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            var suggestions = await _mapboxService.GetAddressSuggestionsAsync(request.Query);
            return Ok(suggestions);
        }


        [HttpPost("create-order")]
        public async Task<IActionResult> CreateOrder([FromBody] CreateOrderRequest request)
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

            try
            {
                // Debug logging for payment method
                Console.WriteLine($"CreateOrder: Received PaymentMethod = {request.PaymentMethod} ({(int)request.PaymentMethod})");

                // Get customer's cart
                var cart = await _context.Carts
                    .Include(c => c.CartItems)
                    .ThenInclude(ci => ci.MenuItem)
                    .FirstOrDefaultAsync(c => c.UserId == userId);

                if (cart == null || !cart.CartItems.Any())
                {
                    return BadRequest(new { message = "Cart is empty" });
                }

                // Calculate totals
                var subtotal = cart.CartItems.Sum(ci => ci.TotalPrice);
                var deliveryFee = 20.00m; // Fixed delivery fee
                var total = subtotal + deliveryFee;

                // Get route information
                var restaurantAddress = "93 Sophia Izedinova Drive";
                var restaurantLocation = await _mapboxService.ValidateAddressAsync(restaurantAddress);
                
                RouteResponse? routeInfo = null;
                if (restaurantLocation.IsValid)
                {
                    try
                    {
                        routeInfo = await _mapboxService.GetRouteAsync(
                            restaurantLocation.Latitude,
                            restaurantLocation.Longitude,
                            request.CustomerLatitude,
                            request.CustomerLongitude
                        );
                    }
                    catch (Exception ex)
                    {
                        // Log error but continue with order creation
                        Console.WriteLine($"Route calculation failed: {ex.Message}");
                    }
                }

                // Create order
                var order = new Order
                {
                    CustomerId = userId,
                    DeliveryAddress = request.DeliveryAddress,
                    DeliveryInstructions = request.DeliveryInstructions,
                    CustomerLatitude = request.CustomerLatitude,
                    CustomerLongitude = request.CustomerLongitude,
                    Subtotal = subtotal,
                    DeliveryFee = deliveryFee,
                    Total = total,
                    Status = OrderStatus.Pending,
                    PaymentStatus = PaymentStatus.Pending,
                    PaymentMethod = request.PaymentMethod,
                    EstimatedDeliveryTimeMinutes = routeInfo?.DurationMinutes,
                    EstimatedDistanceKm = routeInfo?.DistanceKm
                };

                _context.Orders.Add(order);
                await _context.SaveChangesAsync();

                // Create order items
                foreach (var cartItem in cart.CartItems)
                {
                    var orderItem = new OrderItem
                    {
                        OrderId = order.Id,
                        MenuItemId = cartItem.MenuItemId,
                        Quantity = cartItem.Quantity,
                        UnitPrice = cartItem.UnitPrice,
                        TotalPrice = cartItem.TotalPrice
                    };
                    _context.OrderItems.Add(orderItem);
                }

                // Clear cart
                _context.CartItems.RemoveRange(cart.CartItems);
                _context.Carts.Remove(cart);

                await _context.SaveChangesAsync();

                // Return order response
                var orderResponse = new OrderResponse
                {
                    Id = order.Id,
                    CustomerId = order.CustomerId,
                    DriverId = order.DriverId,
                    DeliveryAddress = order.DeliveryAddress,
                    DeliveryInstructions = order.DeliveryInstructions,
                    Subtotal = order.Subtotal,
                    DeliveryFee = order.DeliveryFee,
                    Total = order.Total,
                    Status = order.Status.ToString(),
                    PaymentStatus = order.PaymentStatus.ToString(),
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
                    OrderItems = cart.CartItems.Select(ci => new OrderItemResponse
                    {
                        Id = ci.Id,
                        MenuItemId = ci.MenuItemId,
                        MenuItemName = ci.MenuItem.Name,
                        MenuItemImagePath = ci.MenuItem.ImagePath,
                        Quantity = ci.Quantity,
                        UnitPrice = ci.UnitPrice,
                        TotalPrice = ci.TotalPrice
                    }).ToList()
                };

                return CreatedAtAction(nameof(GetOrder), new { id = order.Id }, orderResponse);
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { message = "An error occurred while creating the order", error = ex.Message });
            }
        }

        [HttpGet("orders/{id}/tracking")]
        public async Task<IActionResult> TrackDelivery(int id)
        {
            var userId = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            try
            {
                var order = await _context.Orders
                    .FirstOrDefaultAsync(o => o.Id == id && o.CustomerId == userId);

                if (order == null)
                {
                    return NotFound(new { message = "Order not found" });
                }

                if (order.Status != OrderStatus.OutForDelivery)
                {
                    return BadRequest(new { message = "Order is not currently out for delivery" });
                }

                var trackingResponse = new DeliveryTrackingResponse
                {
                    OrderId = order.Id,
                    Status = order.Status.ToString(),
                    DriverLatitude = order.DriverLatitude,
                    DriverLongitude = order.DriverLongitude,
                    CustomerLatitude = order.CustomerLatitude ?? 0,
                    CustomerLongitude = order.CustomerLongitude ?? 0,
                    EstimatedDeliveryTimeMinutes = order.EstimatedDeliveryTimeMinutes,
                    LastUpdated = order.UpdatedAt ?? order.CreatedAt
                };

                // If driver location is available, recalculate ETA for real-time tracking
                if (order.DriverLatitude.HasValue && order.DriverLongitude.HasValue &&
                    order.CustomerLatitude.HasValue && order.CustomerLongitude.HasValue)
                {
                    try
                    {
                        var routeInfo = await _mapboxService.GetRouteAsync(
                            order.DriverLatitude.Value,
                            order.DriverLongitude.Value,
                            order.CustomerLatitude.Value,
                            order.CustomerLongitude.Value
                        );

                        trackingResponse.EstimatedDeliveryTimeMinutes = routeInfo.DurationMinutes;
                    }
                    catch (Exception ex)
                    {
                        // Log error but continue with existing ETA
                        Console.WriteLine($"Real-time ETA recalculation failed: {ex.Message}");
                    }
                }

                return Ok(trackingResponse);
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { message = "An error occurred while tracking delivery" });
            }
        }

        [HttpGet("orders/{id}/route")]
        public async Task<IActionResult> GetDeliveryRoute(int id)
        {
            var userId = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            try
            {
                var order = await _context.Orders
                    .FirstOrDefaultAsync(o => o.Id == id && o.CustomerId == userId);

                if (order == null)
                {
                    return NotFound(new { message = "Order not found" });
                }

                // Check if order is in a state where route tracking is available
                if (order.Status == OrderStatus.Pending || order.Status == OrderStatus.Cancelled)
                {
                    return BadRequest(new { message = "Order is not in a trackable state" });
                }

                // Ensure we have both driver and customer coordinates
                if (!order.DriverLatitude.HasValue || !order.DriverLongitude.HasValue ||
                    !order.CustomerLatitude.HasValue || !order.CustomerLongitude.HasValue)
                {
                    return BadRequest(new { message = "Driver or customer location not available" });
                }

                // Get route information from HERE Maps
                var routeInfo = await _mapboxService.GetRouteAsync(
                    order.DriverLatitude.Value,
                    order.DriverLongitude.Value,
                    order.CustomerLatitude.Value,
                    order.CustomerLongitude.Value
                );

                var routeResponse = new RouteDisplayResponse
                {
                    OrderId = order.Id,
                    Status = order.Status.ToString(),
                    DriverLatitude = order.DriverLatitude.Value,
                    DriverLongitude = order.DriverLongitude.Value,
                    CustomerLatitude = order.CustomerLatitude.Value,
                    CustomerLongitude = order.CustomerLongitude.Value,
                    DistanceKm = routeInfo.DistanceKm,
                    DurationMinutes = routeInfo.DurationMinutes,
                    RouteGeometry = routeInfo.RouteGeometry, // Encoded polyline for map display
                    Steps = routeInfo.Steps,
                    LastUpdated = order.UpdatedAt ?? order.CreatedAt
                };

                return Ok(routeResponse);
            }
            catch (Exception ex)
            {
                Console.WriteLine($"Error getting delivery route: {ex.Message}");
                return StatusCode(500, new { message = "An error occurred while getting the delivery route", error = ex.Message });
            }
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
                .Include(o => o.OrderItems)
                .ThenInclude(oi => oi.MenuItem)
                .FirstOrDefaultAsync(o => o.Id == id && o.CustomerId == userId);

            if (order == null)
            {
                return NotFound();
            }

            var response = new OrderResponse
            {
                Id = order.Id,
                CustomerId = order.CustomerId,
                DriverId = order.DriverId,
                DeliveryAddress = order.DeliveryAddress,
                DeliveryInstructions = order.DeliveryInstructions,
                Subtotal = order.Subtotal,
                DeliveryFee = order.DeliveryFee,
                Total = order.Total,
                Status = order.Status.ToString(),
                PaymentStatus = order.PaymentStatus.ToString(),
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
                OrderItems = order.OrderItems.Select(oi => new OrderItemResponse
                {
                    Id = oi.Id,
                    MenuItemId = oi.MenuItemId,
                    MenuItemName = oi.MenuItem.Name,
                    MenuItemImagePath = oi.MenuItem.ImagePath,
                    Quantity = oi.Quantity,
                    UnitPrice = oi.UnitPrice,
                    TotalPrice = oi.TotalPrice
                }).ToList()
            };

            return Ok(response);
        }

        [HttpGet("orders")]
        public async Task<IActionResult> GetCustomerOrders()
        {
            var userId = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var orders = await _context.Orders
                .Include(o => o.OrderItems)
                .ThenInclude(oi => oi.MenuItem)
                .Where(o => o.CustomerId == userId)
                .OrderByDescending(o => o.CreatedAt)
                .ToListAsync();

            var response = orders.Select(order => new OrderResponse
            {
                Id = order.Id,
                CustomerId = order.CustomerId,
                DriverId = order.DriverId,
                DeliveryAddress = order.DeliveryAddress,
                DeliveryInstructions = order.DeliveryInstructions,
                Subtotal = order.Subtotal,
                DeliveryFee = order.DeliveryFee,
                Total = order.Total,
                Status = order.Status.ToString(),
                PaymentStatus = order.PaymentStatus.ToString(),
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
                OrderItems = order.OrderItems.Select(oi => new OrderItemResponse
                {
                    Id = oi.Id,
                    MenuItemId = oi.MenuItemId,
                    MenuItemName = oi.MenuItem.Name,
                    MenuItemImagePath = oi.MenuItem.ImagePath,
                    Quantity = oi.Quantity,
                    UnitPrice = oi.UnitPrice,
                    TotalPrice = oi.TotalPrice
                }).ToList()
            }).ToList();

            return Ok(response);
        }

        [HttpPost("orders/confirm")]
        public async Task<IActionResult> ConfirmOrder([FromBody] OrderConfirmationRequest request)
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

            try
            {
                // Get customer's cart
                var cart = await _context.Carts
                    .Include(c => c.CartItems)
                    .ThenInclude(ci => ci.MenuItem)
                    .FirstOrDefaultAsync(c => c.UserId == userId);

                if (cart == null || !cart.CartItems.Any())
                {
                    return BadRequest(new { message = "Cart is empty" });
                }

                // Validate all items are still available
                var unavailableItems = cart.CartItems
                    .Where(ci => ci.MenuItem.Status != ItemStatus.Available)
                    .ToList();

                if (unavailableItems.Any())
                {
                    return BadRequest(new { 
                        message = "Some items are no longer available", 
                        unavailableItems = unavailableItems.Select(ci => ci.MenuItem.Name).ToList() 
                    });
                }

                // Calculate totals
                var subtotal = cart.CartItems.Sum(ci => ci.TotalPrice);
                var deliveryFee = 20.00m; // Fixed delivery fee
                var total = subtotal + deliveryFee;

                // Get route information
                var restaurantAddress = "93 Sophia Izedinova Drive";
                var restaurantLocation = await _mapboxService.ValidateAddressAsync(restaurantAddress);
                
                RouteResponse? routeInfo = null;
                if (restaurantLocation.IsValid)
                {
                    try
                    {
                        routeInfo = await _mapboxService.GetRouteAsync(
                            restaurantLocation.Latitude,
                            restaurantLocation.Longitude,
                            request.CustomerLatitude,
                            request.CustomerLongitude
                        );
                    }
                    catch (Exception ex)
                    {
                        Console.WriteLine($"Route calculation failed: {ex.Message}");
                    }
                }

                // Create order summary
                var orderSummary = new OrderSummaryResponse
                {
                    Items = cart.CartItems.Select(ci => new OrderItemSummary
                    {
                        MenuItemId = ci.MenuItemId,
                        Name = ci.MenuItem.Name,
                        Description = ci.MenuItem.Description,
                        Quantity = ci.Quantity,
                        UnitPrice = ci.UnitPrice,
                        TotalPrice = ci.TotalPrice,
                        ImagePath = ci.MenuItem.ImagePath
                    }).ToList(),
                    Subtotal = subtotal,
                    DeliveryFee = deliveryFee,
                    Total = total,
                    DeliveryAddress = request.DeliveryAddress,
                    DeliveryInstructions = request.DeliveryInstructions,
                    PaymentMethod = request.PaymentMethod.ToString(),
                    EstimatedDeliveryTimeMinutes = routeInfo?.DurationMinutes ?? 30,
                    EstimatedDistanceKm = routeInfo?.DistanceKm ?? 0
                };

                var confirmationResponse = new OrderConfirmationResponse
                {
                    IsValid = true,
                    OrderSummary = orderSummary,
                    RouteInfo = routeInfo
                };

                // If customer confirms, create the actual order
                if (request.ConfirmOrder)
                {
                    // Create order
                    var order = new Order
                    {
                        CustomerId = userId,
                        DeliveryAddress = request.DeliveryAddress,
                        DeliveryInstructions = request.DeliveryInstructions,
                        CustomerLatitude = request.CustomerLatitude,
                        CustomerLongitude = request.CustomerLongitude,
                        Subtotal = subtotal,
                        DeliveryFee = deliveryFee,
                        Total = total,
                        Status = OrderStatus.Pending,
                        PaymentStatus = request.PaymentMethod == PaymentMethod.CashOnDelivery ? PaymentStatus.AwaitingCash : PaymentStatus.Pending,
                        PaymentMethod = request.PaymentMethod,
                        EstimatedDeliveryTimeMinutes = routeInfo?.DurationMinutes,
                        EstimatedDistanceKm = routeInfo?.DistanceKm
                    };

                    _context.Orders.Add(order);
                    await _context.SaveChangesAsync();

                    // Create order items
                    foreach (var cartItem in cart.CartItems)
                    {
                        var orderItem = new OrderItem
                        {
                            OrderId = order.Id,
                            MenuItemId = cartItem.MenuItemId,
                            Quantity = cartItem.Quantity,
                            UnitPrice = cartItem.UnitPrice,
                            TotalPrice = cartItem.TotalPrice
                        };
                        _context.OrderItems.Add(orderItem);
                    }

                    // Clear cart
                    _context.CartItems.RemoveRange(cart.CartItems);
                    _context.Carts.Remove(cart);

                    await _context.SaveChangesAsync();

                    confirmationResponse.OrderSummary = null; // Clear summary since order is created
                    confirmationResponse.IsValid = true;
                }

                return Ok(confirmationResponse);
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { message = "An error occurred while confirming the order", error = ex.Message });
            }
        }

        [HttpPost("orders/{id}/cancel")]
        public async Task<IActionResult> CancelOrder(int id, [FromBody] CancelOrderRequest request)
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
                .FirstOrDefaultAsync(o => o.Id == id && o.CustomerId == userId);

            if (order == null)
            {
                return NotFound(new { message = "Order not found" });
            }

            // Check if order can be cancelled
            if (order.Status == OrderStatus.Delivered || order.Status == OrderStatus.Cancelled)
            {
                return BadRequest(new { message = "Order cannot be cancelled" });
            }

            if (order.Status == OrderStatus.OutForDelivery)
            {
                return BadRequest(new { message = "Order is already out for delivery and cannot be cancelled" });
            }

            // Cancel the order
            order.Status = OrderStatus.Cancelled;
            order.UpdatedAt = DateTime.UtcNow;

            // Handle payment refund for card payments
            if (order.PaymentMethod == PaymentMethod.Card && order.PaymentStatus == PaymentStatus.Paid)
            {
                order.PaymentStatus = PaymentStatus.Refunded;
                // Note: In a real system, you would integrate with payment gateway for actual refund
            }

            await _context.SaveChangesAsync();

            var response = new CancelOrderResponse
            {
                OrderId = order.Id,
                Status = order.Status.ToString(),
                CancelledAt = order.UpdatedAt.Value,
                Reason = request.Reason,
                Message = "Order cancelled successfully"
            };

            return Ok(response);
        }

        [HttpGet("orders/history")]
        public async Task<IActionResult> GetOrderHistory([FromQuery] int page = 1, [FromQuery] int pageSize = 20)
        {
            var userId = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var orders = await _context.Orders
                .Include(o => o.OrderItems)
                .ThenInclude(oi => oi.MenuItem)
                .Include(o => o.Driver)
                .Where(o => o.CustomerId == userId)
                .OrderByDescending(o => o.CreatedAt)
                .Skip((page - 1) * pageSize)
                .Take(pageSize)
                .ToListAsync();

            var totalCount = await _context.Orders
                .Where(o => o.CustomerId == userId)
                .CountAsync();

            var response = orders.Select(order => new OrderHistoryResponse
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
            }).ToList();

            return Ok(new
            {
                Orders = response,
                TotalCount = totalCount,
                Page = page,
                PageSize = pageSize,
                TotalPages = (int)Math.Ceiling((double)totalCount / pageSize)
            });
        }

        [HttpGet("orders/summary")]
        public async Task<IActionResult> GetCustomerOrderSummary()
        {
            var userId = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var orders = await _context.Orders
                .Include(o => o.OrderItems)
                .ThenInclude(oi => oi.MenuItem)
                .Where(o => o.CustomerId == userId)
                .OrderByDescending(o => o.CreatedAt)
                .ToListAsync();

            if (!orders.Any())
            {
                return Ok(new CustomerOrderSummary
                {
                    TotalOrders = 0,
                    TotalSpent = 0,
                    AverageOrderValue = 0,
                    FirstOrderDate = DateTime.MinValue,
                    LastOrderDate = DateTime.MinValue,
                    OrderHistory = new List<OrderHistoryResponse>()
                });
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
    }
}
