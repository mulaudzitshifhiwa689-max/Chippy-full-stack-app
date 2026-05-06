using System.ComponentModel.DataAnnotations;

namespace Chippy_Backend.DTOs.Cart
{
    public class AddToCartRequest
    {
        [Required]
        public int MenuItemId { get; set; }

        [Required]
        [Range(1, 99)]
        public int Quantity { get; set; } = 1;
    }

    public class UpdateCartItemRequest
    {
        [Required]
        [Range(1, 99)]
        public int Quantity { get; set; }
    }

    public class CartItemResponse
    {
        public int Id { get; set; }
        public int MenuItemId { get; set; }
        public string MenuItemName { get; set; } = string.Empty;
        public string? MenuItemImagePath { get; set; }
        public decimal UnitPrice { get; set; }
        public int Quantity { get; set; }
        public decimal TotalPrice { get; set; }
        public DateTime CreatedAt { get; set; }
    }

    public class CartResponse
    {
        public int CartId { get; set; }
        public List<CartItemResponse> Items { get; set; } = new List<CartItemResponse>();
        public decimal Subtotal { get; set; }
        public decimal DeliveryFee { get; set; } = 20.00m;
        public decimal Total { get; set; }
        public int TotalItems { get; set; }
        public DateTime CreatedAt { get; set; }
        public DateTime? UpdatedAt { get; set; }
    }

    public class CartSummaryResponse
    {
        public int TotalItems { get; set; }
        public decimal Subtotal { get; set; }
        public decimal DeliveryFee { get; set; } = 20.00m;
        public decimal Total { get; set; }
    }
}
