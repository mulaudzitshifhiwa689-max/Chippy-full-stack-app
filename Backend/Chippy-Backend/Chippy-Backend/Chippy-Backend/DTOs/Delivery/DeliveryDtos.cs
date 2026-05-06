using System.ComponentModel.DataAnnotations;
using Chippy_Backend.Models;

namespace Chippy_Backend.DTOs.Delivery
{
    public class AddressValidationRequest
    {
        [Required]
        [StringLength(500)]
        public string Address { get; set; } = string.Empty;

        [StringLength(200)]
        public string? Instructions { get; set; }
    }

    public class AddressValidationResponse
    {
        public bool IsValid { get; set; }
        public string FormattedAddress { get; set; } = string.Empty;
        public decimal Latitude { get; set; }
        public decimal Longitude { get; set; }
        public string? ErrorMessage { get; set; }
    }

    public class RouteResponse
    {
        public decimal DistanceKm { get; set; }
        public int DurationMinutes { get; set; }
        public string RouteGeometry { get; set; } = string.Empty; // GeoJSON route
        public List<RouteStep> Steps { get; set; } = new List<RouteStep>();
    }

    public class RouteStep
    {
        public string Instruction { get; set; } = string.Empty;
        public decimal Distance { get; set; }
        public int Duration { get; set; }
        public string Maneuver { get; set; } = string.Empty;
    }

    public class CreateOrderRequest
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
    }

    public class OrderItemResponse
    {
        public int Id { get; set; }
        public int MenuItemId { get; set; }
        public string MenuItemName { get; set; } = string.Empty;
        public string? MenuItemImagePath { get; set; }
        public int Quantity { get; set; }
        public decimal UnitPrice { get; set; }
        public decimal TotalPrice { get; set; }
    }

    public class OrderResponse
    {
        public int Id { get; set; }
        public string CustomerId { get; set; } = string.Empty;
        public string? DriverId { get; set; }
        public string DeliveryAddress { get; set; } = string.Empty;
        public string? DeliveryInstructions { get; set; }
        public decimal Subtotal { get; set; }
        public decimal DeliveryFee { get; set; }
        public decimal Total { get; set; }
        public string Status { get; set; } = string.Empty;
        public string PaymentStatus { get; set; } = string.Empty;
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
        public List<OrderItemResponse> OrderItems { get; set; } = new List<OrderItemResponse>();
    }

    public class DeliveryTrackingResponse
    {
        public int OrderId { get; set; }
        public string Status { get; set; } = string.Empty;
        public decimal? DriverLatitude { get; set; }
        public decimal? DriverLongitude { get; set; }
        public decimal CustomerLatitude { get; set; }
        public decimal CustomerLongitude { get; set; }
        public int? EstimatedDeliveryTimeMinutes { get; set; }
        public DateTime LastUpdated { get; set; }
    }

    public class RouteDisplayResponse
    {
        public int OrderId { get; set; }
        public string Status { get; set; } = string.Empty;
        public decimal DriverLatitude { get; set; }
        public decimal DriverLongitude { get; set; }
        public decimal CustomerLatitude { get; set; }
        public decimal CustomerLongitude { get; set; }
        public decimal DistanceKm { get; set; }
        public int DurationMinutes { get; set; }
        public string RouteGeometry { get; set; } = string.Empty; // Encoded polyline for map display
        public List<RouteStep> Steps { get; set; } = new List<RouteStep>();
        public DateTime LastUpdated { get; set; }
    }

}
