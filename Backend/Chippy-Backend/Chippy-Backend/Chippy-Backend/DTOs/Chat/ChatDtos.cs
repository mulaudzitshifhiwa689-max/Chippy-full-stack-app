using System.ComponentModel.DataAnnotations;

namespace Chippy_Backend.DTOs.Chat
{
    public class SendMessageRequest
    {
        [Required]
        public int OrderId { get; set; }

        [Required]
        public string ReceiverId { get; set; } = string.Empty;

        [Required]
        [StringLength(500)]
        public string Message { get; set; } = string.Empty;

        public string? AttachmentPath { get; set; }
        public string? AttachmentType { get; set; }
    }

    public class ChatMessageResponse
    {
        public int Id { get; set; }
        public int OrderId { get; set; }
        public string SenderId { get; set; } = string.Empty;
        public string SenderName { get; set; } = string.Empty;
        public string SenderProfileImage { get; set; } = string.Empty;
        public string ReceiverId { get; set; } = string.Empty;
        public string ReceiverName { get; set; } = string.Empty;
        public string Message { get; set; } = string.Empty;
        public bool IsRead { get; set; }
        public string? AttachmentPath { get; set; }
        public string? AttachmentType { get; set; }
        public DateTime CreatedAt { get; set; }
    }

    public class ChatConversationResponse
    {
        public int OrderId { get; set; }
        public string OtherPartyId { get; set; } = string.Empty;
        public string OtherPartyName { get; set; } = string.Empty;
        public string OtherPartyProfileImage { get; set; } = string.Empty;
        public List<ChatMessageResponse> Messages { get; set; } = new List<ChatMessageResponse>();
        public int UnreadCount { get; set; }
        public DateTime LastMessageAt { get; set; }
    }

    public class MarkMessagesReadRequest
    {
        [Required]
        public int OrderId { get; set; }

        [Required]
        public string SenderId { get; set; } = string.Empty;
    }
}
