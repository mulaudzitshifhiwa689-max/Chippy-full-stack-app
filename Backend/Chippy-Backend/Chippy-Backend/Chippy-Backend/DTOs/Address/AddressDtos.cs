using System.ComponentModel.DataAnnotations;

namespace Chippy_Backend.DTOs.Address
{
    public class AddressSuggestionRequest
    {
        [Required]
        [StringLength(500)]
        public string Query { get; set; } = string.Empty;

        [StringLength(200)]
        public string? Instructions { get; set; }
    }

    public class AddressSuggestionResponse
    {
        public List<AddressSuggestion> Suggestions { get; set; } = new List<AddressSuggestion>();
        public bool HasExactMatch { get; set; }
        public string? Message { get; set; }
    }

    public class AddressSuggestion
    {
        public string FormattedAddress { get; set; } = string.Empty;
        public decimal Latitude { get; set; }
        public decimal Longitude { get; set; }
        public string PlaceType { get; set; } = string.Empty; // address, place, poi, etc.
        public string Relevance { get; set; } = string.Empty; // high, medium, low
        public string? StreetNumber { get; set; }
        public string? StreetName { get; set; }
        public string? Suburb { get; set; }
        public string? City { get; set; }
        public string? Province { get; set; }
        public string? PostalCode { get; set; }
        public string? Country { get; set; }
    }

    public class AddressValidationRequest
    {
        [Required]
        [StringLength(500)]
        public string Address { get; set; } = string.Empty;
    }

    public class AddressValidationResponse
    {
        public bool IsValid { get; set; }
        public string FormattedAddress { get; set; } = string.Empty;
        public decimal Latitude { get; set; }
        public decimal Longitude { get; set; }
        public string? ErrorMessage { get; set; }
        public List<AddressSuggestion>? Suggestions { get; set; }
    }
}
