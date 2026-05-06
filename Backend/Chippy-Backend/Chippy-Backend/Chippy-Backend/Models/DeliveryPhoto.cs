using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Chippy_Backend.Models
{
    public class DeliveryPhoto
    {
        public int Id { get; set; }

        [Required]
        public int OrderId { get; set; }
        public Order Order { get; set; } = null!;

        [Required]
        public string DriverId { get; set; } = string.Empty;
        public ApplicationUser Driver { get; set; } = null!;

        [Required]
        [StringLength(500)]
        public string PhotoPath { get; set; } = string.Empty;

        [StringLength(200)]
        public string? Description { get; set; }

        [Column(TypeName = "decimal(10, 8)")]
        public decimal? Latitude { get; set; }

        [Column(TypeName = "decimal(11, 8)")]
        public decimal? Longitude { get; set; }

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    }
}
