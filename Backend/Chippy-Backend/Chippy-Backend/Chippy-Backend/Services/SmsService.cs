using System.Text;
using System.Text.Json;

namespace Chippy_Backend.Services
{
    public interface ISmsService
    {
        Task<bool> SendVerificationCodeAsync(string phoneNumber, string verificationCode);
    }

    public class SmsService : ISmsService
    {
        private readonly IConfiguration _configuration;
        private readonly ILogger<SmsService> _logger;
        private readonly HttpClient _httpClient;

        public SmsService(IConfiguration configuration, ILogger<SmsService> logger, HttpClient httpClient)
        {
            _configuration = configuration;
            _logger = logger;
            _httpClient = httpClient;
        }

        public async Task<bool> SendVerificationCodeAsync(string phoneNumber, string verificationCode)
        {
            try
            {
                var apiKey = _configuration["Clickatell:ApiKey"];
                var apiId = _configuration["Clickatell:ApiId"];

                _logger.LogInformation($"Attempting to send SMS to {phoneNumber} with code {verificationCode}");
                _logger.LogInformation($"ApiKey: {apiKey?.Substring(0, 8)}...");
                _logger.LogInformation($"ApiId: {apiId}");

                if (string.IsNullOrEmpty(apiKey) || string.IsNullOrEmpty(apiId))
                {
                    _logger.LogError("Clickatell configuration is missing - ApiKey: {ApiKey}, ApiId: {ApiId}", 
                        string.IsNullOrEmpty(apiKey), string.IsNullOrEmpty(apiId));
                    return false;
                }

                // Format phone number (remove + and ensure it starts with 27 for South Africa)
                var formattedPhone = FormatPhoneNumber(phoneNumber);
                _logger.LogInformation($"Formatted phone number: {formattedPhone}");

                var message = $"Your Chippy's Corner verification code is: {verificationCode}. This code expires in 10 minutes.";

                // Clickatell REST API endpoint
                var url = "https://platform.clickatell.com/messages/http/send";
                
                var requestData = new
                {
                    apiKey = apiKey,
                    to = formattedPhone,
                    content = message
                };

                var json = JsonSerializer.Serialize(requestData);
                var content = new StringContent(json, Encoding.UTF8, "application/json");

                _logger.LogInformation($"Sending request to Clickatell: {json}");

                var response = await _httpClient.PostAsync(url, content);
                var responseContent = await response.Content.ReadAsStringAsync();

                _logger.LogInformation($"Clickatell response: {response.StatusCode} - {responseContent}");

                if (response.IsSuccessStatusCode)
                {
                    _logger.LogInformation($"SMS sent successfully to {phoneNumber}");
                    return true;
                }
                else
                {
                    _logger.LogError($"Clickatell API error: {response.StatusCode} - {responseContent}");
                    return false;
                }
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Failed to send SMS to {phoneNumber}. Error: {ex.Message}");
                return false;
            }
        }

        private string FormatPhoneNumber(string phoneNumber)
        {
            // Remove all non-digit characters
            var digits = new string(phoneNumber.Where(char.IsDigit).ToArray());
            
            // If it starts with 27, return as is
            if (digits.StartsWith("27"))
            {
                return digits;
            }
            
            // If it starts with 0, replace with 27
            if (digits.StartsWith("0"))
            {
                return "27" + digits.Substring(1);
            }
            
            // If it's already 9 digits, add 27
            if (digits.Length == 9)
            {
                return "27" + digits;
            }
            
            // Return as is if we can't determine the format
            return digits;
        }
    }
}
