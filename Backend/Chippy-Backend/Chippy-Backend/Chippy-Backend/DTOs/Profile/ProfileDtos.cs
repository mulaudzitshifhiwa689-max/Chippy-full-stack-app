using System.ComponentModel.DataAnnotations;

namespace Chippy_Backend.DTOs.Profile
{
    public class ProfileResponse
    {
        public string Email { get; set; } = string.Empty;
        public string PhoneNumber { get; set; } = string.Empty;
        public string FirstName { get; set; } = string.Empty;
        public string LastName { get; set; } = string.Empty;
        public string? BirthDate { get; set; }
        public string? ProfileImagePath { get; set; }
    }

    public class ProfileUpdateRequest
    {
        [Required]
        [MinLength(2)]
        public string FirstName { get; set; } = string.Empty;

        [Required]
        [MinLength(2)]
        public string LastName { get; set; } = string.Empty;

        [Required]
        [Phone]
        public string PhoneNumber { get; set; } = string.Empty;

        // Use yyyy-MM-dd or leave null/empty to not change
        public string? BirthDate { get; set; }
    }
}


