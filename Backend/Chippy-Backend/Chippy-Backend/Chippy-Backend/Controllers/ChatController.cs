using Chippy_Backend.Data;
using Chippy_Backend.DTOs.Chat;
using Chippy_Backend.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.SignalR;
using Microsoft.EntityFrameworkCore;
using System.Security.Claims;

namespace Chippy_Backend.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    [Authorize]
    public class ChatController : ControllerBase
    {
        private readonly AppDbContext _context;
        private readonly IHubContext<Hubs.DeliveryHub> _hubContext;
        private readonly ILogger<ChatController> _logger;

        public ChatController(AppDbContext context, IHubContext<Hubs.DeliveryHub> hubContext, ILogger<ChatController> logger)
        {
            _context = context;
            _hubContext = hubContext;
            _logger = logger;
        }

        [HttpPost("send")]
        public async Task<IActionResult> SendMessage([FromBody] SendMessageRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            // Verify the user has access to this order
            var order = await _context.Orders
                .Include(o => o.Customer)
                .Include(o => o.Driver)
                .FirstOrDefaultAsync(o => o.Id == request.OrderId);

            if (order == null)
            {
                return NotFound(new { message = "Order not found" });
            }

            // Only customer, driver, or chef can send messages
            if (order.CustomerId != userId && order.DriverId != userId && !User.IsInRole(Roles.Chef))
            {
                return BadRequest("You don't have permission to send messages for this order");
            }

            // Verify receiverId is valid
            if (request.ReceiverId != order.CustomerId && request.ReceiverId != order.DriverId)
            {
                return BadRequest(new { message = "Invalid receiver" });
            }

            var chatMessage = new ChatMessage
            {
                OrderId = request.OrderId,
                SenderId = userId,
                ReceiverId = request.ReceiverId,
                Message = request.Message,
                AttachmentPath = request.AttachmentPath,
                AttachmentType = request.AttachmentType,
                CreatedAt = DateTime.UtcNow
            };

            _context.ChatMessages.Add(chatMessage);
            await _context.SaveChangesAsync();

            // Send real-time update
            await _hubContext.Clients.Group($"Order_{request.OrderId}").SendAsync("ChatMessageReceived", new
            {
                MessageId = chatMessage.Id,
                OrderId = request.OrderId,
                SenderId = userId,
                ReceiverId = request.ReceiverId,
                Message = request.Message,
                AttachmentPath = request.AttachmentPath,
                AttachmentType = request.AttachmentType,
                CreatedAt = chatMessage.CreatedAt
            });

            return Ok(new
            {
                messageId = chatMessage.Id,
                message = "Message sent successfully"
            });
        }

        [HttpGet("conversations")]
        public async Task<IActionResult> GetConversations()
        {
            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            // Get orders where user is involved
            var conversations = await _context.ChatMessages
                .Include(cm => cm.Order)
                .Include(cm => cm.Sender)
                .Include(cm => cm.Receiver)
                .Where(cm => cm.SenderId == userId || cm.ReceiverId == userId)
                .GroupBy(cm => cm.OrderId)
                .Select(g => new ChatConversationResponse
                {
                    OrderId = g.Key,
                    OtherPartyId = g.First().SenderId == userId ? g.First().ReceiverId : g.First().SenderId,
                    OtherPartyName = g.First().SenderId == userId 
                        ? $"{g.First().Receiver.FirstName} {g.First().Receiver.LastName}"
                        : $"{g.First().Sender.FirstName} {g.First().Sender.LastName}",
                    OtherPartyProfileImage = g.First().SenderId == userId 
                        ? g.First().Receiver.ProfileImagePath ?? string.Empty
                        : g.First().Sender.ProfileImagePath ?? string.Empty,
                    Messages = g.OrderBy(m => m.CreatedAt)
                        .Select(m => new ChatMessageResponse
                        {
                            Id = m.Id,
                            OrderId = m.OrderId,
                            SenderId = m.SenderId,
                            SenderName = $"{m.Sender.FirstName} {m.Sender.LastName}",
                            SenderProfileImage = m.Sender.ProfileImagePath ?? string.Empty,
                            ReceiverId = m.ReceiverId,
                            ReceiverName = $"{m.Receiver.FirstName} {m.Receiver.LastName}",
                            Message = m.Message,
                            IsRead = m.IsRead,
                            AttachmentPath = m.AttachmentPath,
                            AttachmentType = m.AttachmentType,
                            CreatedAt = m.CreatedAt
                        }).ToList(),
                    UnreadCount = g.Count(m => m.ReceiverId == userId && !m.IsRead),
                    LastMessageAt = g.Max(m => m.CreatedAt)
                })
                .OrderByDescending(item => item.LastMessageAt)
                .ToListAsync();

            return Ok(conversations);
        }

        [HttpGet("conversation/{orderId}")]
        public async Task<IActionResult> GetConversation(int orderId)
        {
            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            // Verify the user has access to this order
            var order = await _context.Orders
                .FirstOrDefaultAsync(o => o.Id == orderId);

            if (order == null)
            {
                return NotFound(new { message = "Order not found" });
            }

            if (order.CustomerId != userId && order.DriverId != userId && !User.IsInRole(Roles.Chef))
            {
                return BadRequest("You don't have permission to view messages for this order");
            }

            var messages = await _context.ChatMessages
                .Include(cm => cm.Sender)
                .Include(cm => cm.Receiver)
                .Where(cm => cm.OrderId == orderId)
                .OrderBy(cm => cm.CreatedAt)
                .Select(cm => new ChatMessageResponse
                {
                    Id = cm.Id,
                    OrderId = cm.OrderId,
                    SenderId = cm.SenderId,
                    SenderName = $"{cm.Sender.FirstName} {cm.Sender.LastName}",
                    SenderProfileImage = cm.Sender.ProfileImagePath ?? string.Empty,
                    ReceiverId = cm.ReceiverId,
                    ReceiverName = $"{cm.Receiver.FirstName} {cm.Receiver.LastName}",
                    Message = cm.Message,
                    IsRead = cm.IsRead,
                    AttachmentPath = cm.AttachmentPath,
                    AttachmentType = cm.AttachmentType,
                    CreatedAt = cm.CreatedAt
                })
                .ToListAsync();

            return Ok(messages);
        }

        [HttpPost("mark-read")]
        public async Task<IActionResult> MarkMessagesAsRead([FromBody] MarkMessagesReadRequest request)
        {
            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var messages = await _context.ChatMessages
                .Where(cm => cm.OrderId == request.OrderId && 
                            cm.SenderId == request.SenderId && 
                            cm.ReceiverId == userId && 
                            !cm.IsRead)
                .ToListAsync();

            foreach (var message in messages)
            {
                message.IsRead = true;
            }

            await _context.SaveChangesAsync();

            // Send real-time update
            await _hubContext.Clients.Group($"Order_{request.OrderId}").SendAsync("MessagesMarkedAsRead", new
            {
                OrderId = request.OrderId,
                SenderId = request.SenderId,
                Timestamp = DateTime.UtcNow
            });

            return Ok(new { message = "Messages marked as read" });
        }

        [HttpGet("unread-count")]
        public async Task<IActionResult> GetUnreadCount()
        {
            var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null)
            {
                return Unauthorized();
            }

            var unreadCount = await _context.ChatMessages
                .CountAsync(cm => cm.ReceiverId == userId && !cm.IsRead);

            return Ok(new { unreadCount });
        }
    }
}
