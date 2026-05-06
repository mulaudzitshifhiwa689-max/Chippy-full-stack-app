using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Chippy_Backend.Models
{
    public enum ItemStatus
    {
        Available = 0,
        Unavailable = 1
    }

    public class MenuItem
    {
        public int Id { get; set; }

        [Required]
        [MaxLength(100)]
        public string Name { get; set; } = string.Empty;

        [MaxLength(500)]
        public string? Description { get; set; }

        [Required]
        [Column(TypeName = "decimal(10,2)")]
        public decimal Price { get; set; }

        [MaxLength(500)]
        public string? ImagePath { get; set; }

        [Required]
        public ItemStatus Status { get; set; } = ItemStatus.Available;

        [Required]
        public int CategoryId { get; set; }

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
        public DateTime? UpdatedAt { get; set; }

        // Navigation property
        [ForeignKey("CategoryId")]
        public virtual MenuCategory Category { get; set; } = null!;
    }
}
