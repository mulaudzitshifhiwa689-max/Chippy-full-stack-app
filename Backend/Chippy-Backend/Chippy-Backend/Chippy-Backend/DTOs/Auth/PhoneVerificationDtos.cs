using System.ComponentModel.DataAnnotations;

namespace Chippy_Backend.DTOs.Auth
{
    public class SendVerificationCodeRequest
    {
        [Required]
        [Phone]
        public string PhoneNumber { get; set; } = string.Empty;
    }

    public class VerifyPhoneRequest
    {
        [Required]
        [Phone]
        public string PhoneNumber { get; set; } = string.Empty;

        [Required]
        [StringLength(6, MinimumLength = 6)]
        public string VerificationCode { get; set; } = string.Empty;
    }

    public class VerificationResponse
    {
        public bool Success { get; set; }
        public string Message { get; set; } = string.Empty;
        public bool IsPhoneVerified { get; set; }
    }
}
