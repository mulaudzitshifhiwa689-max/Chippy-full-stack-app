import 'order_models.dart';

class UpdateOrderStatusRequest {
  final int orderId;
  final String status; // "Preparing" or "Ready"

  UpdateOrderStatusRequest({
    required this.orderId,
    required this.status,
  });

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'status': status,
    };
  }
}

class ChefOrderResponse {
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
  final DateTime createdAt;
  final DateTime? updatedAt;
  final List<ChefOrderItemResponse> orderItems;

  ChefOrderResponse({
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
    required this.createdAt,
    this.updatedAt,
    required this.orderItems,
  });

  factory ChefOrderResponse.fromJson(Map<String, dynamic> json) {
    return ChefOrderResponse(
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
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : null,
      orderItems: (json['orderItems'] as List)
          .map((item) => ChefOrderItemResponse.fromJson(item))
          .toList(),
    );
  }
}

class ChefOrderItemResponse {
  final int id;
  final int menuItemId;
  final String menuItemName;
  final String? menuItemDescription;
  final int quantity;
  final double unitPrice;
  final double totalPrice;
  final String? specialInstructions;

  ChefOrderItemResponse({
    required this.id,
    required this.menuItemId,
    required this.menuItemName,
    this.menuItemDescription,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    this.specialInstructions,
  });

  factory ChefOrderItemResponse.fromJson(Map<String, dynamic> json) {
    return ChefOrderItemResponse(
      id: json['id'],
      menuItemId: json['menuItemId'],
      menuItemName: json['menuItemName'],
      menuItemDescription: json['menuItemDescription'],
      quantity: json['quantity'] is int ? json['quantity'] : int.parse(json['quantity'].toString()),
      unitPrice: (json['unitPrice'] as num).toDouble(),
      totalPrice: (json['totalPrice'] as num).toDouble(),
      specialInstructions: json['specialInstructions'],
    );
  }
}

class OrderStatusUpdateResponse {
  final int orderId;
  final OrderStatus status;
  final DateTime updatedAt;
  final String message;

  OrderStatusUpdateResponse({
    required this.orderId,
    required this.status,
    required this.updatedAt,
    required this.message,
  });

  factory OrderStatusUpdateResponse.fromJson(Map<String, dynamic> json) {
    return OrderStatusUpdateResponse(
      orderId: json['orderId'],
      status: OrderStatus.fromString(json['status']),
      updatedAt: DateTime.parse(json['updatedAt']),
      message: json['message'],
    );
  }
}
