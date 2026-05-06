using Microsoft.AspNetCore.Identity;
using System;

namespace Chippy_Backend.Models
{
    public class ApplicationUser : IdentityUser
    {
        public string FirstName { get; set; } = string.Empty;
        public string LastName { get; set; } = string.Empty;
        public DateOnly? BirthDate { get; set; }
        public string? ProfileImagePath { get; set; }
        public bool IsPhoneVerified { get; set; } = false;
        public string? PhoneVerificationCode { get; set; }
        public DateTime? PhoneVerificationCodeExpiry { get; set; }
    }
}


