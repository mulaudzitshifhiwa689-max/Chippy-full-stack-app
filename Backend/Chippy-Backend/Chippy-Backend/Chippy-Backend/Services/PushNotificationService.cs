using Microsoft.Extensions.Configuration;
using System.Text.Json;

namespace Chippy_Backend.Services
{
    public interface IPushNotificationService
    {
        Task<bool> SendOrderStatusNotificationAsync(string userId, int orderId, string status, string message);
        Task<bool> SendDriverLocationNotificationAsync(string userId, int orderId, decimal latitude, decimal longitude);
        Task<bool> SendNewOrderNotificationAsync(string userId, int orderId, string customerName, decimal total);
        Task<bool> SendOrderReadyNotificationAsync(string userId, int orderId, string customerName, string deliveryAddress);
        Task<bool> SendChatMessageNotificationAsync(string userId, int orderId, string senderName, string message);
        Task<bool> SendDeliveryPhotoNotificationAsync(string userId, int orderId, string driverName);
        Task<bool> SendPromotionNotificationAsync(string userId, string title, string message, string? promotionId = null);
        Task<bool> SendReviewReminderNotificationAsync(string userId, int orderId);
        Task<bool> SendMultipleOrderStatusNotificationsAsync(List<string> userIds, int orderId, string status, string message);
    }

    public class PushNotificationService : IPushNotificationService
    {
        private readonly IConfiguration _configuration;
        private readonly ILogger<PushNotificationService> _logger;
        private readonly HttpClient _httpClient;

        public PushNotificationService(IConfiguration configuration, ILogger<PushNotificationService> logger, HttpClient httpClient)
        {
            _configuration = configuration;
            _logger = logger;
            _httpClient = httpClient;
        }

        public async Task<bool> SendOrderStatusNotificationAsync(string userId, int orderId, string status, string message)
        {
            try
            {
                // In a real implementation, you would integrate with Firebase Cloud Messaging (FCM)
                // or Apple Push Notification Service (APNs)
                
                var notification = new
                {
                    to = userId, // This would be the device token in a real implementation
                    notification = new
                    {
                        title = "Order Update",
                        body = message,
                        sound = "default"
                    },
                    data = new
                    {
                        orderId = orderId,
                        status = status,
                        type = "order_status"
                    }
                };

                _logger.LogInformation($"Sending order status notification to user {userId}: {message}");
                
                // Simulate notification sending
                await Task.Delay(100); // Simulate network delay
                
                _logger.LogInformation($"Order status notification sent successfully to user {userId}");
                return true;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Failed to send order status notification to user {userId}");
                return false;
            }
        }

        public async Task<bool> SendDriverLocationNotificationAsync(string userId, int orderId, decimal latitude, decimal longitude)
        {
            try
            {
                var notification = new
                {
                    to = userId,
                    notification = new
                    {
                        title = "Driver Location Update",
                        body = "Your driver's location has been updated",
                        sound = "default"
                    },
                    data = new
                    {
                        orderId = orderId,
                        latitude = latitude,
                        longitude = longitude,
                        type = "driver_location"
                    }
                };

                _logger.LogInformation($"Sending driver location notification to user {userId} for order {orderId}");
                
                await Task.Delay(100); // Simulate network delay
                
                _logger.LogInformation($"Driver location notification sent successfully to user {userId}");
                return true;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Failed to send driver location notification to user {userId}");
                return false;
            }
        }

        public async Task<bool> SendNewOrderNotificationAsync(string userId, int orderId, string customerName, decimal total)
        {
            try
            {
                var notification = new
                {
                    to = userId,
                    notification = new
                    {
                        title = "New Order",
                        body = $"New order from {customerName} - R{total:F2}",
                        sound = "default"
                    },
                    data = new
                    {
                        orderId = orderId,
                        customerName = customerName,
                        total = total,
                        type = "new_order"
                    }
                };

                _logger.LogInformation($"Sending new order notification to user {userId}");
                
                await Task.Delay(100); // Simulate network delay
                
                _logger.LogInformation($"New order notification sent successfully to user {userId}");
                return true;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Failed to send new order notification to user {userId}");
                return false;
            }
        }

        public async Task<bool> SendOrderReadyNotificationAsync(string userId, int orderId, string customerName, string deliveryAddress)
        {
            try
            {
                var notification = new
                {
                    to = userId,
                    notification = new
                    {
                        title = "Order Ready for Delivery",
                        body = $"Order #{orderId} from {customerName} is ready for pickup",
                        sound = "default"
                    },
                    data = new
                    {
                        orderId = orderId,
                        customerName = customerName,
                        deliveryAddress = deliveryAddress,
                        type = "order_ready"
                    }
                };

                _logger.LogInformation($"Sending order ready notification to user {userId}");
                
                await Task.Delay(100); // Simulate network delay
                
                _logger.LogInformation($"Order ready notification sent successfully to user {userId}");
                return true;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Failed to send order ready notification to user {userId}");
                return false;
            }
        }

        public async Task<bool> SendChatMessageNotificationAsync(string userId, int orderId, string senderName, string message)
        {
            try
            {
                var notification = new
                {
                    to = userId,
                    notification = new
                    {
                        title = $"New message from {senderName}",
                        body = message.Length > 100 ? message.Substring(0, 100) + "..." : message,
                        sound = "default"
                    },
                    data = new
                    {
                        orderId = orderId,
                        senderName = senderName,
                        message = message,
                        type = "chat_message"
                    }
                };

                _logger.LogInformation($"Sending chat message notification to user {userId} for order {orderId}");
                
                await Task.Delay(100); // Simulate network delay
                
                _logger.LogInformation($"Chat message notification sent successfully to user {userId}");
                return true;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Failed to send chat message notification to user {userId}");
                return false;
            }
        }

        public async Task<bool> SendDeliveryPhotoNotificationAsync(string userId, int orderId, string driverName)
        {
            try
            {
                var notification = new
                {
                    to = userId,
                    notification = new
                    {
                        title = "Delivery Photo Received",
                        body = $"Your driver {driverName} has uploaded a delivery photo",
                        sound = "default"
                    },
                    data = new
                    {
                        orderId = orderId,
                        driverName = driverName,
                        type = "delivery_photo"
                    }
                };

                _logger.LogInformation($"Sending delivery photo notification to user {userId} for order {orderId}");
                
                await Task.Delay(100); // Simulate network delay
                
                _logger.LogInformation($"Delivery photo notification sent successfully to user {userId}");
                return true;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Failed to send delivery photo notification to user {userId}");
                return false;
            }
        }

        public async Task<bool> SendPromotionNotificationAsync(string userId, string title, string message, string? promotionId = null)
        {
            try
            {
                var notification = new
                {
                    to = userId,
                    notification = new
                    {
                        title = title,
                        body = message,
                        sound = "default"
                    },
                    data = new
                    {
                        promotionId = promotionId,
                        type = "promotion"
                    }
                };

                _logger.LogInformation($"Sending promotion notification to user {userId}");
                
                await Task.Delay(100); // Simulate network delay
                
                _logger.LogInformation($"Promotion通知成功发送给用户 {userId}");
                return true;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Failed to send promotion notification to user {userId}");
                return false;
            }
        }

        public async Task<bool> SendReviewReminderNotificationAsync(string userId, int orderId)
        {
            try
            {
                var notification = new
                {
                    to = userId,
                    notification = new
                    {
                        title = "How was your order?",
                        body = "Please rate your experience with order #" + orderId,
                        sound = "default"
                    },
                    data = new
                    {
                        orderId = orderId,
                        type = "review_reminder"
                    }
                };

                _logger.LogInformation($"Sending review reminder notification to user {userId} for order {orderId}");
                
                await Task.Delay(100); // Simulate network delay
                
                _logger.LogInformation($"Review reminder notification sent successfully to user {userId}");
                return true;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Failed to send review reminder notification to user {userId}");
                return false;
            }
        }

        public async Task<bool> SendMultipleOrderStatusNotificationsAsync(List<string> userIds, int orderId, string status, string message)
        {
            try
            {
                var tasks = userIds.Select(userId => 
                    SendOrderStatusNotificationAsync(userId, orderId, status, message)).ToArray();
                
                var results = await Task.WhenAll(tasks);
                var successCount = results.Count(r => r);
                
                _logger.LogInformation($"Sent notifications to {successCount}/{userIds.Count} users for order {orderId}");
                
                return successCount > 0;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Failed to send multiple order status notifications for order {orderId}");
                return false;
            }
        }
    }
}
