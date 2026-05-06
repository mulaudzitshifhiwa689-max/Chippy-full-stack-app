using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Chippy_Backend.Models
{
    public enum OrderStatus
    {
        Pending = 0,
        Confirmed = 1,
        Preparing = 2,
        Ready = 3,
        OutForDelivery = 4,
        Delivered = 5,
        Cancelled = 6
    }

    public enum PaymentStatus
    {
        Pending = 0,
        Paid = 1,
        Failed = 2,
        Refunded = 3,
        AwaitingCash = 4
    }

    public enum PaymentMethod
    {
        Card = 0,
        CashOnDelivery = 1
    }

    public class Order
    {
        public int Id { get; set; }

        [Required]
        public string CustomerId { get; set; } = string.Empty;
        public ApplicationUser Customer { get; set; } = null!;

        public string? DriverId { get; set; }
        public ApplicationUser? Driver { get; set; }

        [Required]
        [StringLength(500)]
        public string DeliveryAddress { get; set; } = string.Empty;

        [StringLength(200)]
        public string? DeliveryInstructions { get; set; }

        [Column(TypeName = "decimal(10, 2)")]
        public decimal Subtotal { get; set; }

        [Column(TypeName = "decimal(10, 2)")]
        public decimal DeliveryFee { get; set; }

        [Column(TypeName = "decimal(10, 2)")]
        public decimal Total { get; set; }

        public OrderStatus Status { get; set; } = OrderStatus.Pending;
        public PaymentStatus PaymentStatus { get; set; } = PaymentStatus.Pending;
        public PaymentMethod PaymentMethod { get; set; } = PaymentMethod.Card;

        // Mapbox coordinates
        [Column(TypeName = "decimal(10, 8)")]
        public decimal? CustomerLatitude { get; set; }

        [Column(TypeName = "decimal(11, 8)")]
        public decimal? CustomerLongitude { get; set; }

        [Column(TypeName = "decimal(10, 8)")]
        public decimal? DriverLatitude { get; set; }

        [Column(TypeName = "decimal(11, 8)")]
        public decimal? DriverLongitude { get; set; }

        // Route information
        public int? EstimatedDeliveryTimeMinutes { get; set; }
        public decimal? EstimatedDistanceKm { get; set; }

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
        public DateTime? UpdatedAt { get; set; }
        public DateTime? ConfirmedAt { get; set; }
        public DateTime? DeliveredAt { get; set; }

        public ICollection<OrderItem> OrderItems { get; set; } = new List<OrderItem>();
    }

    public class OrderItem
    {
        public int Id { get; set; }

        public int OrderId { get; set; }
        public Order Order { get; set; } = null!;

        public int MenuItemId { get; set; }
        public MenuItem MenuItem { get; set; } = null!;

        public int Quantity { get; set; }

        [Column(TypeName = "decimal(10, 2)")]
        public decimal UnitPrice { get; set; } // Price at the time of order

        [Column(TypeName = "decimal(10, 2)")]
        public decimal TotalPrice { get; set; } // Quantity * UnitPrice

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    }
}
