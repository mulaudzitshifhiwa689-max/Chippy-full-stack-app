using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Chippy_Backend.Models
{
    public class ChatMessage
    {
        public int Id { get; set; }

        [Required]
        public int OrderId { get; set; }
        public Order Order { get; set; } = null!;

        [Required]
        public string SenderId { get; set; } = string.Empty;
        public ApplicationUser Sender { get; set; } = null!;

        [Required]
        public string ReceiverId { get; set; } = string.Empty;
        public ApplicationUser Receiver { get; set; } = null!;

        [Required]
        [StringLength(500)]
        public string Message { get; set; } = string.Empty;

        public bool IsRead { get; set; } = false;

        // File attachments (optional)
        public string? AttachmentPath { get; set; }
        public string? AttachmentType { get; set; } // "image", "document", etc.

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    }
}
