using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Chippy_Backend.Models
{
    public enum ReviewType
    {
        Restaurant = 0,
        Driver = 1,
        MenuItem = 2,
        Delivery = 3
    }

    public class Review
    {
        public int Id { get; set; }

        [Required]
        public string ReviewerId { get; set; } = string.Empty;
        public ApplicationUser Reviewer { get; set; } = null!;

        public int? OrderId { get; set; }
        public Order? Order { get; set; }

        public int? MenuItemId { get; set; }
        public MenuItem? MenuItem { get; set; }

        public string? RevieweeId { get; set; } // Driver or Restaurant ID
        public ApplicationUser? Reviewee { get; set; }

        [Required]
        public ReviewType Type { get; set; }

        [Required]
        [Range(1, 5)]
        public int Rating { get; set; }

        [StringLength(1000)]
        public string? Comment { get; set; }

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
        public DateTime? UpdatedAt { get; set; }

        // Additional fields for specific review types
        public bool? FoodQuality { get; set; } // For restaurant reviews
        public bool? DeliverySpeed { get; set; } // For driver reviews
        public bool? Communication { get; set; } // For driver reviews
    }
}
