using Microsoft.AspNetCore.SignalR;
using System.Security.Claims;

namespace Chippy_Backend.Hubs
{
    public class DeliveryHub : Hub
    {
        public async Task JoinOrderGroup(int orderId)
        {
            await Groups.AddToGroupAsync(Context.ConnectionId, $"Order_{orderId}");
        }

        public async Task LeaveOrderGroup(int orderId)
        {
            await Groups.RemoveFromGroupAsync(Context.ConnectionId, $"Order_{orderId}");
        }

        public async Task UpdateDriverLocation(int orderId, decimal latitude, decimal longitude)
        {
            await Clients.Group($"Order_{orderId}").SendAsync("DriverLocationUpdated", new
            {
                OrderId = orderId,
                Latitude = latitude,
                Longitude = longitude,
                Timestamp = DateTime.UtcNow
            });
        }

        public async Task UpdateOrderStatus(int orderId, string status)
        {
            await Clients.Group($"Order_{orderId}").SendAsync("OrderStatusUpdated", new
            {
                OrderId = orderId,
                Status = status,
                Timestamp = DateTime.UtcNow
            });
        }

        // Chat functionality
        public async Task SendChatMessage(int orderId, string message, string receiverId)
        {
            var userId = Context.User?.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (userId == null) return;

            await Clients.Group($"Order_{orderId}").SendAsync("ChatMessageReceived", new
            {
                OrderId = orderId,
                SenderId = userId,
                ReceiverId = receiverId,
                Message = message,
                Timestamp = DateTime.UtcNow
            });
        }

        // Push notification handlers
        public async Task SendPushNotification(string userId, string title, string message)
        {
            await Clients.User(userId).SendAsync("PushNotification", new
            {
                Title = title,
                Message = message,
                Timestamp = DateTime.UtcNow
            });
        }

        // Real-time GPS tracking
        public async Task StartLocationTracking(int orderId, string driverId)
        {
            await Groups.AddToGroupAsync(Context.ConnectionId, $"LocationTracking_{orderId}");
            
            await Clients.Group($"Order_{orderId}").SendAsync("LocationTrackingStarted", new
            {
                OrderId = orderId,
                DriverId = driverId,
                Timestamp = DateTime.UtcNow
            });
        }

        public async Task StopLocationTracking(int orderId)
        {
            await Groups.RemoveFromGroupAsync(Context.ConnectionId, $"LocationTracking_{orderId}");
            
            await Clients.Group($"Order_{orderId}").SendAsync("LocationTrackingStopped", new
            {
                OrderId = orderId,
                Timestamp = DateTime.UtcNow
            });
        }

        // Delivery photo upload notification
        public async Task NotifyDeliveryPhoto(int orderId, string photoPath)
        {
            await Clients.Group($"Order_{orderId}").SendAsync("DeliveryPhotoUploaded", new
            {
                OrderId = orderId,
                PhotoPath = photoPath,
                Timestamp = DateTime.UtcNow
            });
        }
    }
}
