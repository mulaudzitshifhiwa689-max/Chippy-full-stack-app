using System.ComponentModel.DataAnnotations;

namespace Chippy_Backend.DTOs.Analytics
{
    public class OrderHistoryResponse
    {
        public int Id { get; set; }
        public string Status { get; set; } = string.Empty;
        public string PaymentStatus { get; set; } = string.Empty;
        public string PaymentMethod { get; set; } = string.Empty;
        public decimal Total { get; set; }
        public string DeliveryAddress { get; set; } = string.Empty;
        public string? DriverName { get; set; }
        public DateTime CreatedAt { get; set; }
        public DateTime? ConfirmedAt { get; set; }
        public DateTime? DeliveredAt { get; set; }
        public int ItemCount { get; set; }
        public List<OrderItemHistory> Items { get; set; } = new List<OrderItemHistory>();
    }

    public class OrderItemHistory
    {
        public string Name { get; set; } = string.Empty;
        public int Quantity { get; set; }
        public decimal UnitPrice { get; set; }
        public decimal TotalPrice { get; set; }
    }

    public class OrderAnalyticsResponse
    {
        public OrderStats Stats { get; set; } = new OrderStats();
        public List<OrderTrend> Trends { get; set; } = new List<OrderTrend>();
        public List<PopularItem> PopularItems { get; set; } = new List<PopularItem>();
        public List<OrderHistoryResponse> RecentOrders { get; set; } = new List<OrderHistoryResponse>();
    }

    public class OrderStats
    {
        public int TotalOrders { get; set; }
        public int CompletedOrders { get; set; }
        public int CancelledOrders { get; set; }
        public int PendingOrders { get; set; }
        public decimal TotalRevenue { get; set; }
        public decimal AverageOrderValue { get; set; }
        public int TotalItemsOrdered { get; set; }
        public decimal AverageDeliveryTimeMinutes { get; set; }
    }

    public class OrderTrend
    {
        public DateTime Date { get; set; }
        public int OrderCount { get; set; }
        public decimal Revenue { get; set; }
    }

    public class PopularItem
    {
        public int MenuItemId { get; set; }
        public string Name { get; set; } = string.Empty;
        public int OrderCount { get; set; }
        public int TotalQuantity { get; set; }
        public decimal TotalRevenue { get; set; }
    }

    public class CustomerOrderSummary
    {
        public int TotalOrders { get; set; }
        public decimal TotalSpent { get; set; }
        public decimal AverageOrderValue { get; set; }
        public DateTime FirstOrderDate { get; set; }
        public DateTime LastOrderDate { get; set; }
        public List<OrderHistoryResponse> OrderHistory { get; set; } = new List<OrderHistoryResponse>();
    }

    public class DriverPerformanceResponse
    {
        public string DriverId { get; set; } = string.Empty;
        public string DriverName { get; set; } = string.Empty;
        public int TotalDeliveries { get; set; }
        public decimal TotalDistanceKm { get; set; }
        public decimal AverageDeliveryTimeMinutes { get; set; }
        public decimal TotalEarnings { get; set; }
        public DateTime LastDeliveryDate { get; set; }
        public List<DeliveryHistory> RecentDeliveries { get; set; } = new List<DeliveryHistory>();
    }

    public class DeliveryHistory
    {
        public int OrderId { get; set; }
        public string CustomerName { get; set; } = string.Empty;
        public string DeliveryAddress { get; set; } = string.Empty;
        public decimal DistanceKm { get; set; }
        public int DeliveryTimeMinutes { get; set; }
        public DateTime DeliveredAt { get; set; }
    }
}
