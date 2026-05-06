using Chippy_Backend.Data;
using Chippy_Backend.DTOs.Reviews;
using Chippy_Backend.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Security.Claims;

namespace Chippy_Backend.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    [Authorize]
    public class ReviewsController : ControllerBase
    {
        private readonly AppDbContext _context;
        private readonly ILogger<ReviewsController> _logger;

        public ReviewsController(AppDbContext context, ILogger<ReviewsController> logger)
        {
            _context = context;
            _logger = logger;
        }

        [HttpPost]
        public async Task<IActionResult> CreateReview([FromBody] CreateReviewRequest request)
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

            // Check if user has already reviewed this entity for this order
            var existingReview = await _context.Reviews
                .FirstOrDefaultAsync(r => r.ReviewerId == userId && 
                                         r.OrderId == request.OrderId && 
                                         r.Type == request.Type &&
                                         ((request.MenuItemId == null && r.MenuItemId == null) || 
                                          (request.MenuItemId != null && r.MenuItemId == request.MenuItemId)) &&
                                         ((request.RevieweeId == null && r.RevieweeId == null) || 
                                          (request.RevieweeId != null && r.RevieweeId == request.RevieweeId)));

            if (existingReview != null)
            {
                return BadRequest(new { message = "You have already reviewed this item" });
            }

            // Verify the order exists and user was involved
            if (request.OrderId.HasValue)
            {
                var order = await _context.Orders
                    .FirstOrDefaultAsync(o => o.Id == request.OrderId.Value);

                if (order == null)
                {
                    return NotFound(new { message = "Order not found" });
                }

                if (order.CustomerId != userId && order.DriverId != userId)
                {
                    return BadRequest(new { message = "You can only review orders you were involved in" });
                }
            }

            var review = new Review
            {
                ReviewerId = userId,
                OrderId = request.OrderId,
                MenuItemId = request.MenuItemId,
                RevieweeId = request.RevieweeId,
                Type = request.Type,
                Rating = request.Rating,
                Comment = request.Comment,
                FoodQuality = request.FoodQuality,
                DeliverySpeed = request.DeliverySpeed,
                Communication = request.Communication,
                CreatedAt = DateTime.UtcNow
            };

            _context.Reviews.Add(review);
            await _context.SaveChangesAsync();

            return Ok(new { message = "Review created successfully", reviewId = review.Id });
        }

        [HttpGet("order/{orderId}")]
        public async Task<IActionResult> GetOrderReviews(int orderId)
        {
            var reviews = await _context.Reviews
                .Include(r => r.Reviewer)
                .Include(r => r.MenuItem)
                .Include(r => r.Reviewee)
                .Where(r => r.OrderId == orderId)
                .Select(r => new ReviewResponse
                {
                    Id = r.Id,
                    ReviewerId = r.ReviewerId,
                    ReviewerName = $"{r.Reviewer.FirstName} {r.Reviewer.LastName}",
                    ReviewerProfileImage = r.Reviewer.ProfileImagePath ?? string.Empty,
                    OrderId = r.OrderId,
                    MenuItemId = r.MenuItemId,
                    MenuItemName = r.MenuItem != null ? r.MenuItem.Name : null,
                    RevieweeId = r.RevieweeId,
                    RevieweeName = r.Reviewee != null ? $"{r.Reviewee.FirstName} {r.Reviewee.LastName}" : null,
                    Type = r.Type,
                    Rating = r.Rating,
                    Comment = r.Comment,
                    FoodQuality = r.FoodQuality,
                    DeliverySpeed = r.DeliverySpeed,
                    Communication = r.Communication,
                    CreatedAt = r.CreatedAt,
                    UpdatedAt = r.UpdatedAt
                })
                .ToListAsync();

            return Ok(reviews);
        }

        [HttpGet("menu-item/{menuItemId}")]
        [AllowAnonymous]
        public async Task<IActionResult> GetMenuItemReviews(int menuItemId)
        {
            var reviews = await _context.Reviews
                .Include(r => r.Reviewer)
                .Where(r => r.MenuItemId == menuItemId)
                .Select(r => new ReviewResponse
                {
                    Id = r.Id,
                    ReviewerId = r.ReviewerId,
                    ReviewerName = $"{r.Reviewer.FirstName} {r.Reviewer.LastName}",
                    ReviewerProfileImage = r.Reviewer.ProfileImagePath ?? string.Empty,
                    OrderId = r.OrderId,
                    MenuItemId = r.MenuItemId,
                    RevieweeId = r.RevieweeId,
                    Type = r.Type,
                    Rating = r.Rating,
                    Comment = r.Comment,
                    FoodQuality = r.FoodQuality,
                    DeliverySpeed = r.DeliverySpeed,
                    Communication = r.Communication,
                    CreatedAt = r.CreatedAt,
                    UpdatedAt = r.UpdatedAt
                })
                .OrderByDescending(r => r.CreatedAt)
                .ToListAsync();

            return Ok(reviews);
        }

        [HttpGet("driver/{driverId}")]
        [AllowAnonymous]
        public async Task<IActionResult> GetDriverReviews(string driverId)
        {
            var reviews = await _context.Reviews
                .Include(r => r.Reviewer)
                .Where(r => r.RevieweeId == driverId && r.Type == ReviewType.Driver)
                .Select(r => new ReviewResponse
                {
                    Id = r.Id,
                    ReviewerId = r.ReviewerId,
                    ReviewerName = $"{r.Reviewer.FirstName} {r.Reviewer.LastName}",
                    ReviewerProfileImage = r.Reviewer.ProfileImagePath ?? string.Empty,
                    OrderId = r.OrderId,
                    MenuItemId = r.MenuItemId,
                    RevieweeId = r.RevieweeId,
                    Type = r.Type,
                    Rating = r.Rating,
                    Comment = r.Comment,
                    FoodQuality = r.FoodQuality,
                    DeliverySpeed = r.DeliverySpeed,
                    Communication = r.Communication,
                    CreatedAt = r.CreatedAt,
                    UpdatedAt = r.UpdatedAt
                })
                .OrderByDescending(r => r.CreatedAt)
                .ToListAsync();

            return Ok(reviews);
        }

        [HttpGet("summary/menu-item/{menuItemId}")]
        [AllowAnonymous]
        public async Task<IActionResult> GetMenuItemReviewSummary(int menuItemId)
        {
            var reviews = await _context.Reviews
                .Where(r => r.MenuItemId == menuItemId)
                .ToListAsync();

            var summary = new ReviewSummaryResponse
            {
                TotalReviews = reviews.Count,
                AverageRating = reviews.Any() ? reviews.Average(r => r.Rating) : 0,
                RatingDistribution = reviews.GroupBy(r => r.Rating)
                    .ToDictionary(g => g.Key, g => g.Count()),
                AverageFoodQuality = reviews.Where(r => r.FoodQuality.HasValue)
                    .Select(r => r.FoodQuality.Value ? 1.0 : 0.0)
                    .DefaultIfEmpty(0)
                    .Average()
            };

            return Ok(summary);
        }

        [HttpGet("summary/driver/{driverId}")]
        [AllowAnonymous]
        public async Task<IActionResult> GetDriverReviewSummary(string driverId)
        {
            var reviews = await _context.Reviews
                .Where(r => r.RevieweeId == driverId && r.Type == ReviewType.Driver)
                .ToListAsync();

            var summary = new ReviewSummaryResponse
            {
                TotalReviews = reviews.Count,
                AverageRating = reviews.Any() ? reviews.Average(r => r.Rating) : 0,
                RatingDistribution = reviews.GroupBy(r => r.Rating)
                    .ToDictionary(g => g.Key, g => g.Count()),
                AverageDeliverySpeed = reviews.Where(r => r.DeliverySpeed.HasValue)
                    .Select(r => r.DeliverySpeed.Value ? 1.0 : 0.0)
                    .DefaultIfEmpty(0)
                    .Average(),
                AverageCommunication = reviews.Where(r => r.Communication.HasValue)
                    .Select(r => r.Communication.Value ? 1.0 : 0.0)
                    .DefaultIfEmpty(0)
                    .Average()
            };

            return Ok(summary);
        }

        [HttpPut("{id}")]
        public async Task<IActionResult> UpdateReview(int id, [FromBody] UpdateReviewRequest request)
        {
            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var review = await _context.Reviews
                .FirstOrDefaultAsync(r => r.Id == id && r.ReviewerId == userId);

            if (review == null)
            {
                return NotFound(new { message = "Review not found" });
            }

            review.Rating = request.Rating;
            review.Comment = request.Comment;
            review.FoodQuality = request.FoodQuality;
            review.DeliverySpeed = request.DeliverySpeed;
            review.Communication = request.Communication;
            review.UpdatedAt = DateTime.UtcNow;

            await _context.SaveChangesAsync();

            return Ok(new { message = "Review updated successfully" });
        }

        [HttpDelete("{id}")]
        public async Task<IActionResult> DeleteReview(int id)
        {
            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var review = await _context.Reviews
                .FirstOrDefaultAsync(r => r.Id == id && r.ReviewerId == userId);

            if (review == null)
            {
                return NotFound(new { message = "Review not found" });
            }

            _context.Reviews.Remove(review);
            await _context.SaveChangesAsync();

            return Ok(new { message = "Review deleted successfully" });
        }
    }
}
