using System.ComponentModel.DataAnnotations;
using Chippy_Backend.Models;

namespace Chippy_Backend.DTOs.Reviews
{
    public class CreateReviewRequest
    {
        [Required]
        public ReviewType Type { get; set; }

        public int? OrderId { get; set; }
        public int? MenuItemId { get; set; }
        public string? RevieweeId { get; set; }

        [Required]
        [Range(1, 5)]
        public int Rating { get; set; }

        [StringLength(1000)]
        public string? Comment { get; set; }

        // Additional fields for specific review types
        public bool? FoodQuality { get; set; }
        public bool? DeliverySpeed { get; set; }
        public bool? Communication { get; set; }
    }

    public class ReviewResponse
    {
        public int Id { get; set; }
        public string ReviewerId { get; set; } = string.Empty;
        public string ReviewerName { get; set; } = string.Empty;
        public string ReviewerProfileImage { get; set; } = string.Empty;
        public int? OrderId { get; set; }
        public int? MenuItemId { get; set; }
        public string? MenuItemName { get; set; }
        public string? RevieweeId { get; set; }
        public string? RevieweeName { get; set; }
        public ReviewType Type { get; set; }
        public int Rating { get; set; }
        public string? Comment { get; set; }
        public bool? FoodQuality { get; set; }
        public bool? DeliverySpeed { get; set; }
        public bool? Communication { get; set; }
        public DateTime CreatedAt { get; set; }
        public DateTime? UpdatedAt { get; set; }
    }

    public class ReviewSummaryResponse
    {
        public int TotalReviews { get; set; }
        public double AverageRating { get; set; }
        public Dictionary<int, int> RatingDistribution { get; set; } = new Dictionary<int, int>();
        
        // Specific rating summaries
        public double? AverageFoodQuality { get; set; }
        public double? AverageDeliverySpeed { get; set; }
        public double? AverageCommunication { get; set; }
    }

    public class UpdateReviewRequest
    {
        [Required]
        [Range(1, 5)]
        public int Rating { get; set; }

        [StringLength(1000)]
        public string? Comment { get; set; }

        public bool? FoodQuality { get; set; }
        public bool? DeliverySpeed { get; set; }
        public bool? Communication { get; set; }
    }
}
