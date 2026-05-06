import 'order_models.dart';
import 'profile_models.dart';

class AcceptOrderRequest {
  final int orderId;
  final double? driverLatitude;
  final double? driverLongitude;

  AcceptOrderRequest({
    required this.orderId,
    this.driverLatitude,
    this.driverLongitude,
  });

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'driverLatitude': driverLatitude,
      'driverLongitude': driverLongitude,
    };
  }
}

class AcceptMultipleOrdersRequest {
  final List<int> orderIds;

  AcceptMultipleOrdersRequest({
    required this.orderIds,
  });

  Map<String, dynamic> toJson() {
    return {
      'orderIds': orderIds,
    };
  }
}

class UpdateDriverLocationRequest {
  final int orderId;
  final double latitude;
  final double longitude;

  UpdateDriverLocationRequest({
    required this.orderId,
    required this.latitude,
    required this.longitude,
  });

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}

class DriverOrderResponse {
  final int id;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String deliveryAddress;
  final String? deliveryInstructions;
  final double subtotal;
  final double deliveryFee;
  final double total;
  final OrderStatus status;
  final PaymentStatus paymentStatus;
  final PaymentMethodEnum paymentMethod;
  final double? customerLatitude;
  final double? customerLongitude;
  final double? driverLatitude;
  final double? driverLongitude;
  final int? estimatedDeliveryTimeMinutes;
  final double? estimatedDistanceKm;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? confirmedAt;
  final DateTime? deliveredAt;
  final List<DriverOrderItemResponse> orderItems;

  DriverOrderResponse({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.deliveryAddress,
    this.deliveryInstructions,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.status,
    required this.paymentStatus,
    required this.paymentMethod,
    this.customerLatitude,
    this.customerLongitude,
    this.driverLatitude,
    this.driverLongitude,
    this.estimatedDeliveryTimeMinutes,
    this.estimatedDistanceKm,
    required this.createdAt,
    this.updatedAt,
    this.confirmedAt,
    this.deliveredAt,
    required this.orderItems,
  });

  factory DriverOrderResponse.fromJson(Map<String, dynamic> json) {
    return DriverOrderResponse(
      id: json['id'],
      customerId: json['customerId'],
      customerName: json['customerName'],
      customerPhone: json['customerPhone'],
      deliveryAddress: json['deliveryAddress'],
      deliveryInstructions: json['deliveryInstructions'],
      subtotal: (json['subtotal'] as num).toDouble(),
      deliveryFee: (json['deliveryFee'] as num).toDouble(),
      total: (json['total'] as num).toDouble(),
      status: OrderStatus.fromString(json['status']),
      paymentStatus: PaymentStatus.fromString(json['paymentStatus']),
      paymentMethod: json['paymentMethod'] is int 
          ? PaymentMethod.fromInt(json['paymentMethod'])
          : PaymentMethod.fromString(json['paymentMethod']),
      customerLatitude: json['customerLatitude']?.toDouble(),
      customerLongitude: json['customerLongitude']?.toDouble(),
      driverLatitude: json['driverLatitude']?.toDouble(),
      driverLongitude: json['driverLongitude']?.toDouble(),
      estimatedDeliveryTimeMinutes: json['estimatedDeliveryTimeMinutes'],
      estimatedDistanceKm: json['estimatedDistanceKm']?.toDouble(),
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : null,
      confirmedAt: json['confirmedAt'] != null ? DateTime.parse(json['confirmedAt']) : null,
      deliveredAt: json['deliveredAt'] != null ? DateTime.parse(json['deliveredAt']) : null,
      orderItems: (json['orderItems'] as List)
          .map((item) => DriverOrderItemResponse.fromJson(item))
          .toList(),
    );
  }
}

class DriverOrderItemResponse {
  final int id;
  final int menuItemId;
  final String menuItemName;
  final String? menuItemDescription;
  final int quantity;
  final double unitPrice;
  final double totalPrice;

  DriverOrderItemResponse({
    required this.id,
    required this.menuItemId,
    required this.menuItemName,
    this.menuItemDescription,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
  });

  factory DriverOrderItemResponse.fromJson(Map<String, dynamic> json) {
    return DriverOrderItemResponse(
      id: json['id'],
      menuItemId: json['menuItemId'],
      menuItemName: json['menuItemName'],
      menuItemDescription: json['menuItemDescription'],
      quantity: json['quantity'] is int ? json['quantity'] : int.parse(json['quantity'].toString()),
      unitPrice: (json['unitPrice'] as num).toDouble(),
      totalPrice: (json['totalPrice'] as num).toDouble(),
    );
  }
}

class MarkOrderDeliveredRequest {
  final int orderId;
  final String? deliveryNotes;

  MarkOrderDeliveredRequest({
    required this.orderId,
    this.deliveryNotes,
  });

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'deliveryNotes': deliveryNotes,
    };
  }
}

class DriverDeliveryResponse {
  final int orderId;
  final OrderStatus status;
  final PaymentStatus paymentStatus;
  final DateTime deliveredAt;
  final String? deliveryNotes;
  final String message;

  DriverDeliveryResponse({
    required this.orderId,
    required this.status,
    required this.paymentStatus,
    required this.deliveredAt,
    this.deliveryNotes,
    required this.message,
  });

  factory DriverDeliveryResponse.fromJson(Map<String, dynamic> json) {
    return DriverDeliveryResponse(
      orderId: json['orderId'],
      status: OrderStatus.fromString(json['status']),
      paymentStatus: PaymentStatus.fromString(json['paymentStatus']),
      deliveredAt: DateTime.parse(json['deliveredAt']),
      deliveryNotes: json['deliveryNotes'],
      message: json['message'],
    );
  }
}

class DriverLocationResponse {
  final int orderId;
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final int? estimatedDeliveryTimeMinutes;
  final double? estimatedDistanceKm;
  final String? routeGeometry;

  DriverLocationResponse({
    required this.orderId,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    this.estimatedDeliveryTimeMinutes,
    this.estimatedDistanceKm,
    this.routeGeometry,
  });

  factory DriverLocationResponse.fromJson(Map<String, dynamic> json) {
    return DriverLocationResponse(
      orderId: json['orderId'],
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      timestamp: DateTime.parse(json['timestamp']),
      estimatedDeliveryTimeMinutes: json['estimatedDeliveryTimeMinutes'],
      estimatedDistanceKm: json['estimatedDistanceKm']?.toDouble(),
      routeGeometry: json['routeGeometry'],
    );
  }
}

class DriverProfileResponse extends ProfileResponse {
  final String id;

  DriverProfileResponse({
    required this.id,
    required super.email,
    required super.phoneNumber,
    required super.firstName,
    required super.lastName,
    super.birthDate,
    super.profileImagePath,
  });

  factory DriverProfileResponse.fromJson(Map<String, dynamic> json) {
    return DriverProfileResponse(
      id: json['id'],
      email: json['email'] ?? '',
      phoneNumber: json['phoneNumber'] ?? '',
      firstName: json['firstName'] ?? '',
      lastName: json['lastName'] ?? '',
      birthDate: json['birthDate'],
      profileImagePath: json['profileImagePath'],
    );
  }
}

class DriverStatusResponse {
  final String status;
  final int activeOrdersCount;
  final String message;

  DriverStatusResponse({
    required this.status,
    required this.activeOrdersCount,
    required this.message,
  });

  factory DriverStatusResponse.fromJson(Map<String, dynamic> json) {
    return DriverStatusResponse(
      status: json['status'],
      activeOrdersCount: json['activeOrdersCount'],
      message: json['message'],
    );
  }
}

class UpdateDeliveryStatusRequest {
  final String? status;
  final double? latitude;
  final double? longitude;

  UpdateDeliveryStatusRequest({
    this.status,
    this.latitude,
    this.longitude,
  });

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}

class TestRouteRequest {
  final double startLat;
  final double startLng;
  final double endLat;
  final double endLng;

  TestRouteRequest({
    required this.startLat,
    required this.startLng,
    required this.endLat,
    required this.endLng,
  });

  Map<String, dynamic> toJson() {
    return {
      'startLat': startLat,
      'startLng': startLng,
      'endLat': endLat,
      'endLng': endLng,
    };
  }
}
