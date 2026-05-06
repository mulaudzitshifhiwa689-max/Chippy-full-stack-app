using System.ComponentModel.DataAnnotations;

namespace Chippy_Backend.DTOs.DeliveryPhotos
{
    public class UploadDeliveryPhotoRequest
    {
        [Required]
        public int OrderId { get; set; }

        [StringLength(200)]
        public string? Description { get; set; }

        public double? Latitude { get; set; }
        public double? Longitude { get; set; }
    }

    public class DeliveryPhotoResponse
    {
        public int Id { get; set; }
        public int OrderId { get; set; }
        public string DriverId { get; set; } = string.Empty;
        public string DriverName { get; set; } = string.Empty;
        public string PhotoPath { get; set; } = string.Empty;
        public string? Description { get; set; }
        public double? Latitude { get; set; }
        public double? Longitude { get; set; }
        public DateTime CreatedAt { get; set; }
    }

    public class MultipleDeliveryPhotosRequest
    {
        [Required]
        public int OrderId { get; set; }

        [StringLength(200)]
        public string? Description { get; set; }

        public double? Latitude { get; set; }
        public double? Longitude { get; set; }
    }
}
