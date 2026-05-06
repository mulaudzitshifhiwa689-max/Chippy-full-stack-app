using System.ComponentModel.DataAnnotations;
using Chippy_Backend.Models;
using Chippy_Backend.DTOs.Delivery;

namespace Chippy_Backend.DTOs.Orders
{
    public class OrderConfirmationRequest
    {
        [Required]
        [StringLength(500)]
        public string DeliveryAddress { get; set; } = string.Empty;

        [StringLength(200)]
        public string? DeliveryInstructions { get; set; }

        [Required]
        public decimal CustomerLatitude { get; set; }

        [Required]
        public decimal CustomerLongitude { get; set; }

        [Required]
        public PaymentMethod PaymentMethod { get; set; }

        public bool ConfirmOrder { get; set; } = false;
    }

    public class OrderConfirmationResponse
    {
        public bool IsValid { get; set; }
        public string? ErrorMessage { get; set; }
        public OrderSummaryResponse? OrderSummary { get; set; }
        public RouteResponse? RouteInfo { get; set; }
    }

    public class OrderSummaryResponse
    {
        public List<OrderItemSummary> Items { get; set; } = new List<OrderItemSummary>();
        public decimal Subtotal { get; set; }
        public decimal DeliveryFee { get; set; }
        public decimal Total { get; set; }
        public string DeliveryAddress { get; set; } = string.Empty;
        public string? DeliveryInstructions { get; set; }
        public string PaymentMethod { get; set; } = string.Empty;
        public int EstimatedDeliveryTimeMinutes { get; set; }
        public decimal EstimatedDistanceKm { get; set; }
    }

    public class OrderItemSummary
    {
        public int MenuItemId { get; set; }
        public string Name { get; set; } = string.Empty;
        public string? Description { get; set; }
        public int Quantity { get; set; }
        public decimal UnitPrice { get; set; }
        public decimal TotalPrice { get; set; }
        public string? ImagePath { get; set; }
    }

    public class CancelOrderRequest
    {
        [Required]
        public int OrderId { get; set; }

        [StringLength(500)]
        public string? Reason { get; set; }
    }

    public class CancelOrderResponse
    {
        public int OrderId { get; set; }
        public string Status { get; set; } = string.Empty;
        public DateTime CancelledAt { get; set; }
        public string? Reason { get; set; }
        public string Message { get; set; } = string.Empty;
    }
}
