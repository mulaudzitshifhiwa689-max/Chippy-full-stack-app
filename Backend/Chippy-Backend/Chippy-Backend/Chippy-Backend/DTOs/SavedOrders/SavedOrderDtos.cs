using System.ComponentModel.DataAnnotations;

namespace Chippy_Backend.DTOs.SavedOrders
{
    public class SaveOrderRequest
    {
        [Required]
        public int OriginalOrderId { get; set; }

        [Required]
        [StringLength(100)]
        public string Name { get; set; } = string.Empty;

        [StringLength(500)]
        public string? Notes { get; set; }
    }
    
    public class SavedOrderResponse
    {
        public int Id { get; set; }
        public string UserId { get; set; } = string.Empty;
        public int OriginalOrderId { get; set; }
        public string Name { get; set; } = string.Empty;
        public string? Notes { get; set; }
        public DateTime CreatedAt { get; set; }
        public DateTime LastUsedAt { get; set; }
        public int UseCount { get; set; }
        
        // Order details for quick reference
        public string OrderDate { get; set; } = string.Empty;
        public decimal Total { get; set; }
        public List<string> ItemNames { get; set; } = new List<string>();
    }

    public class ReorderFromSavedRequest
    {
        [Required]
        public int SavedOrderId { get; set; }

        [Required]
        [StringLength(500)]
        public string DeliveryAddress { get; set; } = string.Empty;

        [StringLength(200)]
        public string? DeliveryInstructions { get; set; }

        [Required]
        public decimal CustomerLatitude { get; set; }

        [Required]
        public decimal CustomerLongitude { get; set; }
    }

    public class UpdateSavedOrderRequest
    {
        [Required]
        [StringLength(100)]
        public string Name { get; set; } = string.Empty;

        [StringLength(500)]
        public string? Notes { get; set; }
    }
}
