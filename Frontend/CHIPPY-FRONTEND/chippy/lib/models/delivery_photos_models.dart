class UploadDeliveryPhotoRequest {
  final int orderId;
  final String? description;
  final double? latitude;
  final double? longitude;

  UploadDeliveryPhotoRequest({
    required this.orderId,
    this.description,
    this.latitude,
    this.longitude,
  });

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}

class DeliveryPhotoResponse {
  final int id;
  final int orderId;
  final String driverId;
  final String driverName;
  final String photoPath;
  final String? description;
  final double? latitude;
  final double? longitude;
  final DateTime createdAt;

  DeliveryPhotoResponse({
    required this.id,
    required this.orderId,
    required this.driverId,
    required this.driverName,
    required this.photoPath,
    this.description,
    this.latitude,
    this.longitude,
    required this.createdAt,
  });

  factory DeliveryPhotoResponse.fromJson(Map<String, dynamic> json) {
    return DeliveryPhotoResponse(
      id: json['id'],
      orderId: json['orderId'],
      driverId: json['driverId'],
      driverName: json['driverName'],
      photoPath: json['photoPath'],
      description: json['description'],
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

class MultipleDeliveryPhotosRequest {
  final int orderId;
  final String? description;
  final double? latitude;
  final double? longitude;

  MultipleDeliveryPhotosRequest({
    required this.orderId,
    this.description,
    this.latitude,
    this.longitude,
  });

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}
