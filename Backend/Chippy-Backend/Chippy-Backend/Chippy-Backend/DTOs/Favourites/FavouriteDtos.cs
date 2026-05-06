using System.ComponentModel.DataAnnotations;

namespace Chippy_Backend.DTOs.Favourites
{
    public class AddToFavouritesRequest
    {
        [Required]
        public int MenuItemId { get; set; }
    }

    public class RemoveFromFavouritesRequest
    {
        [Required]
        public int MenuItemId { get; set; }
    }

    public class FavouriteItemResponse
    {
        public int Id { get; set; }
        public int MenuItemId { get; set; }
        public string MenuItemName { get; set; } = string.Empty;
        public string? MenuItemDescription { get; set; }
        public decimal MenuItemPrice { get; set; }
        public string? MenuItemImagePath { get; set; }
        public int CategoryId { get; set; }
        public string CategoryName { get; set; } = string.Empty;
        public DateTime AddedAt { get; set; }
    }

    public class FavouritesResponse
    {
        public List<FavouriteItemResponse> Items { get; set; } = new List<FavouriteItemResponse>();
        public int TotalCount { get; set; }
    }

    public class FavouriteStatusResponse
    {
        public int MenuItemId { get; set; }
        public bool IsFavourite { get; set; }
    }
}
