using System.ComponentModel.DataAnnotations;

namespace Chippy_Backend.DTOs.Driver
{
    public class AcceptOrderRequest
    {
        [Required]
        public int OrderId { get; set; }

        public decimal? DriverLatitude { get; set; }
        public decimal? DriverLongitude { get; set; }
    }

    public class AcceptMultipleOrdersRequest
    {
        [Required]
        public List<int> OrderIds { get; set; } = new List<int>();
    }

    public class UpdateDriverLocationRequest
    {
        [Required]
        public int OrderId { get; set; }

        [Required]
        public decimal Latitude { get; set; }

        [Required]
        public decimal Longitude { get; set; }
    }

    public class MarkOrderDeliveredRequest
    {
        [Required]
        public int OrderId { get; set; }

        public string? DeliveryNotes { get; set; }
    }

    public class DriverOrderResponse
    {
        public int Id { get; set; }
        public string CustomerId { get; set; } = string.Empty;
        public string CustomerName { get; set; } = string.Empty;
        public string CustomerPhone { get; set; } = string.Empty;
        public string DeliveryAddress { get; set; } = string.Empty;
        public string? DeliveryInstructions { get; set; }
        public decimal Subtotal { get; set; }
        public decimal DeliveryFee { get; set; }
        public decimal Total { get; set; }
        public string Status { get; set; } = string.Empty;
        public string PaymentStatus { get; set; } = string.Empty;
        public string PaymentMethod { get; set; } = string.Empty;
        public decimal? CustomerLatitude { get; set; }
        public decimal? CustomerLongitude { get; set; }
        public decimal? DriverLatitude { get; set; }
        public decimal? DriverLongitude { get; set; }
        public int? EstimatedDeliveryTimeMinutes { get; set; }
        public decimal? EstimatedDistanceKm { get; set; }
        public DateTime CreatedAt { get; set; }
        public DateTime? UpdatedAt { get; set; }
        public DateTime? ConfirmedAt { get; set; }
        public DateTime? DeliveredAt { get; set; }
        public List<DriverOrderItemResponse> OrderItems { get; set; } = new List<DriverOrderItemResponse>();
    }

    public class DriverOrderItemResponse
    {
        public int Id { get; set; }
        public int MenuItemId { get; set; }
        public string MenuItemName { get; set; } = string.Empty;
        public string? MenuItemDescription { get; set; }
        public int Quantity { get; set; }
        public decimal UnitPrice { get; set; }
        public decimal TotalPrice { get; set; }
    }

    public class DriverDeliveryResponse
    {
        public int OrderId { get; set; }
        public string Status { get; set; } = string.Empty;
        public string PaymentStatus { get; set; } = string.Empty;
        public DateTime DeliveredAt { get; set; }
        public string? DeliveryNotes { get; set; }
        public string Message { get; set; } = string.Empty;
    }

    public class DriverLocationResponse
    {
        public int OrderId { get; set; }
        public decimal Latitude { get; set; }
        public decimal Longitude { get; set; }
        public DateTime Timestamp { get; set; }
        public int? EstimatedDeliveryTimeMinutes { get; set; }
        public decimal? EstimatedDistanceKm { get; set; }
        public string? RouteGeometry { get; set; }
    }

    public class TestRouteRequest
    {
        [Required]
        public decimal StartLat { get; set; }
        
        [Required]
        public decimal StartLng { get; set; }
        
        [Required]
        public decimal EndLat { get; set; }
        
        [Required]
        public decimal EndLng { get; set; }
    }
}
