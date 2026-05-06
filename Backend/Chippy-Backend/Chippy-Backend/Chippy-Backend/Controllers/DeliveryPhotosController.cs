using Chippy_Backend.Data;
using Chippy_Backend.DTOs.DeliveryPhotos;
using Chippy_Backend.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.SignalR;
using Microsoft.EntityFrameworkCore;
using System.Security.Claims;

namespace Chippy_Backend.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    [Authorize(Roles = Roles.DeliveryDriver)]
    public class DeliveryPhotosController : ControllerBase
    {
        private readonly AppDbContext _context;
        private readonly IHubContext<Hubs.DeliveryHub> _hubContext;
        private readonly ILogger<DeliveryPhotosController> _logger;
        private readonly IWebHostEnvironment _webHostEnvironment;

        public DeliveryPhotosController(AppDbContext context, IHubContext<Hubs.DeliveryHub> hubContext, 
            ILogger<DeliveryPhotosController> logger, IWebHostEnvironment webHostEnvironment)
        {
            _context = context;
            _hubContext = hubContext;
            _logger = logger;
            _webHostEnvironment = webHostEnvironment;
        }

        [HttpPost("upload")]
        public async Task<IActionResult> UploadDeliveryPhoto([FromForm] UploadDeliveryPhotoRequest request, IFormFile file)
        {
            if (request == null)
            {
                return BadRequest(new { message = "Invalid request" });
            }

            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            // Verify the order exists and belongs to this driver
            var order = await _context.Orders
                .FirstOrDefaultAsync(o => o.Id == request.OrderId && o.DriverId == userId);

            if (order == null)
            {
                return NotFound(new { message = "Order not found or not assigned to you" });
            }

            if (order.Status != OrderStatus.OutForDelivery && order.Status != OrderStatus.Delivered)
            {
                return BadRequest(new { message = "Cannot upload photos for this order status" });
            }

            if (file == null || file.Length == 0)
            {
                return BadRequest(new { message = "No file uploaded or empty file" });
            }

            // Validate coordinates manually
            if (request.Latitude.HasValue && (request.Latitude.Value < -90 || request.Latitude.Value > 90))
            {
                return BadRequest(new { message = "Latitude must be between -90 and 90" });
            }

            if (request.Longitude.HasValue && (request.Longitude.Value < -180 || request.Longitude.Value > 180))
            {
                return BadRequest(new { message = "Longitude must be between -180 and 180" });
            }

            // Validate file type (only allow images)
            var allowedTypes = new[] { "image/jpeg", "image/png", "image/jpg", "image/webp" };
            if (!allowedTypes.Contains(file.ContentType.ToLower()))
            {
                return BadRequest(new { message = "Only image files are allowed" });
            }

            // Validate file size (max 10MB)
            if (file.Length > 10 * 1024 * 1024)
            {
                return BadRequest(new { message = "File size cannot exceed 10MB" });
            }

            try
            {
                // Create upload directory if it doesn't exist
                var uploadPath = Path.Combine(_webHostEnvironment.WebRootPath, "uploads", "delivery");
                if (!Directory.Exists(uploadPath))
                {
                    Directory.CreateDirectory(uploadPath);
                }

                // Generate unique filename
                var fileExtension = Path.GetExtension(file.FileName);
                var fileName = $"{Guid.NewGuid()}_{DateTime.UtcNow:yyyyMMddHHmmss}{fileExtension}";
                var filePath = Path.Combine(uploadPath, fileName);

                // Save file
                using (var stream = new FileStream(filePath, FileMode.Create))
                {
                    await file.CopyToAsync(stream);
                }

                var relativePath = $"uploads/delivery/{fileName}";

                var deliveryPhoto = new DeliveryPhoto
                {
                    OrderId = request.OrderId,
                    DriverId = userId,
                    PhotoPath = relativePath,
                    Description = request.Description,
                    Latitude = request.Latitude.HasValue ? (decimal?)request.Latitude.Value : null,
                    Longitude = request.Longitude.HasValue ? (decimal?)request.Longitude.Value : null,
                    CreatedAt = DateTime.UtcNow
                };

                _context.DeliveryPhotos.Add(deliveryPhoto);
                await _context.SaveChangesAsync();

                // Send real-time notification
                await _hubContext.Clients.Group($"Order_{request.OrderId}").SendAsync("DeliveryPhotoUploaded", new
                {
                    OrderId = request.OrderId,
                    PhotoId = deliveryPhoto.Id,
                    PhotoPath = relativePath,
                    Description = request.Description,
                    Timestamp = DateTime.UtcNow
                });

                var response = new DeliveryPhotoResponse
                {
                    Id = deliveryPhoto.Id,
                    OrderId = deliveryPhoto.OrderId,
                    DriverId = deliveryPhoto.DriverId,
                    DriverName = "", // Will be populated from order relationship if needed
                    PhotoPath = deliveryPhoto.PhotoPath,
                    Description = deliveryPhoto.Description,
                    Latitude = deliveryPhoto.Latitude.HasValue ? (double?)deliveryPhoto.Latitude.Value : null,
                    Longitude = deliveryPhoto.Longitude.HasValue ? (double?)deliveryPhoto.Longitude.Value : null,
                    CreatedAt = deliveryPhoto.CreatedAt
                };

                return Ok(response);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Error uploading delivery photo for order {request.OrderId}");
                return StatusCode(500, new { message = "Error uploading file" });
            }
        }

        [HttpGet("order/{orderId}")]
        public async Task<IActionResult> GetOrderDeliveryPhotos(int orderId)
        {
            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            // Verify the user has access to this order
            var order = await _context.Orders
                .Include(o => o.Driver)
                .FirstOrDefaultAsync(o => o.Id == orderId);

            if (order == null)
            {
                return NotFound(new { message = "Order not found" });
            }

            if (order.CustomerId != userId && order.DriverId != userId && !User.IsInRole(Roles.Chef))
            {
                return BadRequest("You don't have permission to view photos for this order");
            }

            var photos = await _context.DeliveryPhotos
                .Include(dp => dp.Driver)
                .Where(dp => dp.OrderId == orderId)
                .Select(dp => new DeliveryPhotoResponse
                {
                    Id = dp.Id,
                    OrderId = dp.OrderId,
                    DriverId = dp.DriverId,
                    DriverName = $"{dp.Driver.FirstName} {dp.Driver.LastName}",
                    PhotoPath = dp.PhotoPath,
                    Description = dp.Description,
                    Latitude = dp.Latitude.HasValue ? (double?)dp.Latitude.Value : null,
                    Longitude = dp.Longitude.HasValue ? (double?)dp.Longitude.Value : null,
                    CreatedAt = dp.CreatedAt
                })
                .OrderBy(dp => dp.CreatedAt)
                .ToListAsync();

            return Ok(photos);
        }

        [HttpDelete("{id}")]
        public async Task<IActionResult> DeleteDeliveryPhoto(int id)
        {
            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var photo = await _context.DeliveryPhotos
                .FirstOrDefaultAsync(dp => dp.Id == id && dp.DriverId == userId);

            if (photo == null)
            {
                return NotFound(new { message = "Photo not found" });
            }

            // Only allow deletion within 1 day of upload
            if (photo.CreatedAt.AddDays(1) < DateTime.UtcNow)
            {
                return BadRequest(new { message = "Cannot delete photos older than 24 hours" });
            }

            try
            {
                // Delete physical file
                var fullPath = Path.Combine(_webHostEnvironment.WebRootPath, photo.PhotoPath);
                if (System.IO.File.Exists(fullPath))
                {
                    System.IO.File.Delete(fullPath);
                }

                // Remove from database
                _context.DeliveryPhotos.Remove(photo);
                await _context.SaveChangesAsync();

                return Ok(new { message = "Photo deleted successfully" });
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Error deleting delivery photo {id}");
                return StatusCode(500, new { message = "Error deleting file" });
            }
        }
    }
}
