
enum OrderStatus {
  pending,
  confirmed,
  preparing,
  ready,
  outForDelivery,
  delivered,
  cancelled;

  static OrderStatus fromString(String status) {
    print('Parsing order status: "$status"');
    switch (status.toLowerCase()) {
      case 'pending':
        return OrderStatus.pending;
      case 'confirmed':
        return OrderStatus.confirmed;
      case 'preparing':
        return OrderStatus.preparing;
      case 'ready':
        return OrderStatus.ready;
      case 'outfordelivery':
      case 'out_for_delivery':
        return OrderStatus.outForDelivery;
      case 'delivered':
        return OrderStatus.delivered;
      case 'cancelled':
        return OrderStatus.cancelled;
      default:
        print('Unknown order status: "$status" - defaulting to pending');
        return OrderStatus.pending;
    }
  }

  String get value {
    switch (this) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.confirmed:
        return 'Confirmed';
      case OrderStatus.preparing:
        return 'Preparing';
      case OrderStatus.ready:
        return 'Ready';
      case OrderStatus.outForDelivery:
        return 'OutForDelivery';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  String get displayName {
    switch (this) {
      case OrderStatus.pending:
        return 'Processing';
      case OrderStatus.confirmed:
        return 'Confirmed';
      case OrderStatus.preparing:
        return 'Being Prepared';
      case OrderStatus.ready:
        return 'Ready for Pickup';
      case OrderStatus.outForDelivery:
        return 'Out for Delivery';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }
}

enum PaymentStatus {
  pending,
  paid,
  failed,
  refunded,
  awaitingCash;

  static PaymentStatus fromString(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return PaymentStatus.pending;
      case 'paid':
        return PaymentStatus.paid;
      case 'failed':
        return PaymentStatus.failed;
      case 'refunded':
        return PaymentStatus.refunded;
      case 'awaitingcash':
      case 'awaiting_cash':
        return PaymentStatus.awaitingCash;
      default:
        return PaymentStatus.pending;
    }
  }

  String get displayName {
    switch (this) {
      case PaymentStatus.pending:
        return 'Payment Pending';
      case PaymentStatus.paid:
        return 'Paid';
      case PaymentStatus.failed:
        return 'Payment Failed';
      case PaymentStatus.refunded:
        return 'Refunded';
      case PaymentStatus.awaitingCash:
        return 'Awaiting Cash Payment';
    }
  }
}

class PaymentMethod {
  static PaymentMethodEnum fromString(String method) {
    switch (method.toLowerCase()) {
      case 'card':
      case 'cardpayment':
      case 'card_payment':
        return PaymentMethodEnum.card;
      case 'cashondelivery':
      case 'cash_on_delivery':
        return PaymentMethodEnum.cashOnDelivery;
      default:
        return PaymentMethodEnum.cashOnDelivery; // Default to cash on delivery
    }
  }

  static PaymentMethodEnum fromInt(int method) {
    switch (method) {
      case 0:
        return PaymentMethodEnum.card; // Backend: Card = 0
      case 1:
        return PaymentMethodEnum.cashOnDelivery; // Backend: CashOnDelivery = 1
      default:
        return PaymentMethodEnum.cashOnDelivery; // Default to cash on delivery
    }
  }

  // Now that enum indexes match backend, index can be used directly
  static int toInt(PaymentMethodEnum method) {
    return method.index; // card=0, cashOnDelivery=1
  }

  static String getDisplayName(PaymentMethodEnum method) {
    switch (method) {
      case PaymentMethodEnum.card:
        return 'Card Payment';
      case PaymentMethodEnum.cashOnDelivery:
        return 'Cash on Delivery';
    }
  }
}

enum PaymentMethodEnum {
  card,           // index 0 = Backend Card
  cashOnDelivery, // index 1 = Backend CashOnDelivery 
}

class OrderItemResponse {
  final int id;
  final int menuItemId;
  final String menuItemName;
  final String? menuItemImagePath;
  final int quantity;
  final double unitPrice;
  final double totalPrice;
  final String? notes;

  OrderItemResponse({
    required this.id,
    required this.menuItemId,
    required this.menuItemName,
    this.menuItemImagePath,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    this.notes,
  });

  factory OrderItemResponse.fromJson(Map<String, dynamic> json) {
    print('OrderItemResponse.fromJson - Raw JSON: $json');
    print('OrderItemResponse.fromJson - JSON type analysis:');
    print('  id: ${json['id']} (type: ${json['id'].runtimeType})');
    print('  menuItemId: ${json['menuItemId']} (type: ${json['menuItemId'].runtimeType})');
    print('  quantity: ${json['quantity']} (type: ${json['quantity'].runtimeType})');
    print('  unitPrice: ${json['unitPrice']} (type: ${json['unitPrice'].runtimeType})');
    
    return OrderItemResponse(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      menuItemId: json['menuItemId'] is int ? json['menuItemId'] : int.parse(json['menuItemId'].toString()),
      menuItemName: json['menuItemName']?.toString() ?? '',
      menuItemImagePath: json['menuItemImagePath']?.toString(),
      quantity: json['quantity'] is int ? json['quantity'] : int.parse(json['quantity'].toString()),
      unitPrice: (json['unitPrice'] as num).toDouble(),
      totalPrice: (json['totalPrice'] as num).toDouble(),
      notes: json['notes']?.toString(),
    );
  }
}

class OrderResponse {
  final int id;
  final String customerId;
  final String? driverId;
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
  final List<OrderItemResponse> orderItems;

  OrderResponse({
    required this.id,
    required this.customerId,
    this.driverId,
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

  factory OrderResponse.fromJson(Map<String, dynamic> json) {
    print('OrderResponse.fromJson - Raw JSON: $json');
    print('OrderResponse.fromJson - JSON type analysis:');
    print('  id: ${json['id']} (type: ${json['id'].runtimeType})');
    print('  status: ${json['status']} (type: ${json['status'].runtimeType})');
    print('  paymentMethod: ${json['paymentMethod']} (type: ${json['paymentMethod'].runtimeType})');
    print('  paymentStatus: ${json['paymentStatus']} (type: ${json['paymentStatus'].runtimeType})');
    print('  createdAt: ${json['createdAt']} (type: ${json['createdAt'].runtimeType})');
    
    return OrderResponse(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      customerId: json['customerId'] ?? '',
      driverId: json['driverId'],
      deliveryAddress: json['deliveryAddress'] ?? '',
      deliveryInstructions: json['deliveryInstructions'],
      subtotal: (json['subtotal'] as num).toDouble(),
      deliveryFee: (json['deliveryFee'] as num).toDouble(),
      total: (json['total'] as num).toDouble(),
      status: OrderStatus.fromString(json['status']?.toString() ?? 'pending'),
      paymentStatus: PaymentStatus.fromString(json['paymentStatus']?.toString() ?? 'pending'),
      paymentMethod: _parsePaymentMethodSafe(json['paymentMethod']),
      customerLatitude: json['customerLatitude']?.toDouble(),
      customerLongitude: json['customerLongitude']?.toDouble(),
      driverLatitude: json['driverLatitude']?.toDouble(),
      driverLongitude: json['driverLongitude']?.toDouble(),
      estimatedDeliveryTimeMinutes: json['estimatedDeliveryTimeMinutes'],
      estimatedDistanceKm: json['estimatedDistanceKm']?.toDouble(),
      createdAt: DateTime.parse(json['createdAt'].toString()),
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt'].toString()) : null,
      confirmedAt: json['confirmedAt'] != null ? DateTime.parse(json['confirmedAt'].toString()) : null,
      deliveredAt: json['deliveredAt'] != null ? DateTime.parse(json['deliveredAt'].toString()) : null,
      orderItems: (json['orderItems'] as List?)
          ?.map((item) => OrderItemResponse.fromJson(item))
          .toList() ?? [],
    );
  }

  static PaymentMethodEnum _parsePaymentMethodSafe(dynamic paymentMethod) {
    print('PaymentMethod parsing: $paymentMethod (type: ${paymentMethod.runtimeType})');
    
    try {
      if (paymentMethod == null) {
        print('PaymentMethod is null, defaulting to cashOnDelivery');
        return PaymentMethodEnum.cashOnDelivery;
      }
      
      if (paymentMethod is int) {
        print('Parsing PaymentMethod as int: $paymentMethod');
        return PaymentMethod.fromInt(paymentMethod);
      } 
      
      if (paymentMethod is String) {
        print('Parsing PaymentMethod as string: $paymentMethod');
        return PaymentMethod.fromString(paymentMethod);
      }
      
      // Try to parse as string first, then int
      String strValue = paymentMethod.toString();
      print('Converting to string and parsing: $strValue');
      
      // Check if it's a numeric string
      if (RegExp(r'^\d+$').hasMatch(strValue)) {
        print('Parsing numeric string as int: $strValue');
        return PaymentMethod.fromInt(int.parse(strValue));
      } else {
        print('Parsing as string: $strValue');
        return PaymentMethod.fromString(strValue);
      }
    } catch (e) {
      print('Error parsing payment method: $e, defaulting to cashOnDelivery');
      return PaymentMethodEnum.cashOnDelivery;
    }
  }

  bool get isActive => status != OrderStatus.delivered && status != OrderStatus.cancelled;
  bool get canBeCancelled => status == OrderStatus.pending || status == OrderStatus.confirmed;
  bool get isOutForDelivery => status == OrderStatus.outForDelivery;
  
  // Backward compatibility getters
  double get totalAmount => total;
  List<OrderItemResponse> get items => orderItems;
  DateTime get orderDate => createdAt;
}

class CreateOrderRequest {
  final String deliveryAddress;
  final String? deliveryInstructions;
  final double customerLatitude;
  final double customerLongitude;
  final PaymentMethodEnum paymentMethod;

  CreateOrderRequest({
    required this.deliveryAddress,
    this.deliveryInstructions,
    required this.customerLatitude,
    required this.customerLongitude,
    required this.paymentMethod,
  });

  Map<String, dynamic> toJson() {
    return {
      'deliveryAddress': deliveryAddress,
      'deliveryInstructions': deliveryInstructions,
      'customerLatitude': customerLatitude,
      'customerLongitude': customerLongitude,
      'paymentMethod': PaymentMethod.toInt(paymentMethod),
    };
  }
}

class OrderConfirmationRequest {
  final String deliveryAddress;
  final String? deliveryInstructions;
  final double customerLatitude;
  final double customerLongitude;
  final PaymentMethodEnum paymentMethod;
  final bool confirmOrder;

  OrderConfirmationRequest({
    required this.deliveryAddress,
    this.deliveryInstructions,
    required this.customerLatitude,
    required this.customerLongitude,
    required this.paymentMethod,
    this.confirmOrder = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'deliveryAddress': deliveryAddress,
      'deliveryInstructions': deliveryInstructions,
      'customerLatitude': customerLatitude,
      'customerLongitude': customerLongitude,
      'paymentMethod': PaymentMethod.toInt(paymentMethod),
      'confirmOrder': confirmOrder,
    };
  }
}

class OrderConfirmationResponse {
  final bool isValid;
  final String? errorMessage;
  final OrderSummaryResponse? orderSummary;
  final RouteResponse? routeInfo;

  OrderConfirmationResponse({
    required this.isValid,
    this.errorMessage,
    this.orderSummary,
    this.routeInfo,
  });

  factory OrderConfirmationResponse.fromJson(Map<String, dynamic> json) {
    return OrderConfirmationResponse(
      isValid: json['isValid'] ?? false,
      errorMessage: json['errorMessage'],
      orderSummary: json['orderSummary'] != null 
          ? OrderSummaryResponse.fromJson(json['orderSummary'])
          : null,
      routeInfo: json['routeInfo'] != null 
          ? RouteResponse.fromJson(json['routeInfo'])
          : null,
    );
  }
}

class OrderSummaryResponse {
  final List<OrderItemSummary> items;
  final double subtotal;
  final double deliveryFee;
  final double total;
  final String deliveryAddress;
  final String? deliveryInstructions;
  final String paymentMethod;
  final int estimatedDeliveryTimeMinutes;
  final double estimatedDistanceKm;

  OrderSummaryResponse({
    required this.items,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.deliveryAddress,
    this.deliveryInstructions,
    required this.paymentMethod,
    required this.estimatedDeliveryTimeMinutes,
    required this.estimatedDistanceKm,
  });

  factory OrderSummaryResponse.fromJson(Map<String, dynamic> json) {
    return OrderSummaryResponse(
      items: (json['items'] as List)
          .map((item) => OrderItemSummary.fromJson(item))
          .toList(),
      subtotal: (json['subtotal'] as num).toDouble(),
      deliveryFee: (json['deliveryFee'] as num).toDouble(),
      total: (json['total'] as num).toDouble(),
      deliveryAddress: json['deliveryAddress'],
      deliveryInstructions: json['deliveryInstructions'],
      paymentMethod: json['paymentMethod'],
      estimatedDeliveryTimeMinutes: json['estimatedDeliveryTimeMinutes'],
      estimatedDistanceKm: (json['estimatedDistanceKm'] as num).toDouble(),
    );
  }
}

class OrderItemSummary {
  final int menuItemId;
  final String name;
  final String? description;
  final int quantity;
  final double unitPrice;
  final double totalPrice;
  final String? imagePath;

  OrderItemSummary({
    required this.menuItemId,
    required this.name,
    this.description,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    this.imagePath,
  });

  factory OrderItemSummary.fromJson(Map<String, dynamic> json) {
    return OrderItemSummary(
      menuItemId: json['menuItemId'] is int ? json['menuItemId'] : int.parse(json['menuItemId'].toString()),
      name: json['name'],
      description: json['description'],
      quantity: json['quantity'] is int ? json['quantity'] : int.parse(json['quantity'].toString()),
      unitPrice: (json['unitPrice'] as num).toDouble(),
      totalPrice: (json['totalPrice'] as num).toDouble(),
      imagePath: json['imagePath'],
    );
  }
}

class RouteResponse {
  final double distanceKm;
  final int durationMinutes;
  final String routeGeometry;
  final List<RouteStep> steps;

  RouteResponse({
    required this.distanceKm,
    required this.durationMinutes,
    required this.routeGeometry,
    required this.steps,
  });

  factory RouteResponse.fromJson(Map<String, dynamic> json) {
    return RouteResponse(
      distanceKm: (json['distanceKm'] as num).toDouble(),
      durationMinutes: json['durationMinutes'],
      routeGeometry: json['routeGeometry'] ?? '',
      steps: (json['steps'] as List?)
          ?.map((step) => RouteStep.fromJson(step))
          .toList() ?? [],
    );
  }
}

class RouteStep {
  final String instruction;
  final double distance;
  final int duration;
  final String maneuver;

  RouteStep({
    required this.instruction,
    required this.distance,
    required this.duration,
    required this.maneuver,
  });

  factory RouteStep.fromJson(Map<String, dynamic> json) {
    return RouteStep(
      instruction: json['instruction'] ?? '',
      distance: (json['distance'] as num).toDouble(),
      duration: json['duration'] ?? 0,
      maneuver: json['maneuver'] ?? '',
    );
  }
}

class DeliveryTrackingResponse {
  final int orderId;
  final OrderStatus status;
  final double? driverLatitude;
  final double? driverLongitude;
  final double customerLatitude;
  final double customerLongitude;
  final int? estimatedDeliveryTimeMinutes;
  final DateTime lastUpdated;

  DeliveryTrackingResponse({
    required this.orderId,
    required this.status,
    this.driverLatitude,
    this.driverLongitude,
    required this.customerLatitude,
    required this.customerLongitude,
    this.estimatedDeliveryTimeMinutes,
    required this.lastUpdated,
  });

  factory DeliveryTrackingResponse.fromJson(Map<String, dynamic> json) {
    print('DeliveryTrackingResponse.fromJson - Raw JSON: $json');
    
    return DeliveryTrackingResponse(
      orderId: json['orderId'] ?? 0,
      status: OrderStatus.fromString(json['status'] ?? 'pending'),
      driverLatitude: json['driverLatitude']?.toDouble(),
      driverLongitude: json['driverLongitude']?.toDouble(),
      customerLatitude: (json['customerLatitude'] as num?)?.toDouble() ?? 0.0,
      customerLongitude: (json['customerLongitude'] as num?)?.toDouble() ?? 0.0,
      estimatedDeliveryTimeMinutes: json['estimatedDeliveryTimeMinutes'],
      lastUpdated: json['lastUpdated'] != null 
          ? DateTime.parse(json['lastUpdated'].toString())
          : DateTime.now(),
    );
  }
}

class RouteDisplayResponse {
  final int orderId;
  final OrderStatus status;
  final double driverLatitude;
  final double driverLongitude;
  final double customerLatitude;
  final double customerLongitude;
  final double distanceKm;
  final int durationMinutes;
  final String routeGeometry;
  final List<RouteStep> steps;
  final DateTime lastUpdated;

  RouteDisplayResponse({
    required this.orderId,
    required this.status,
    required this.driverLatitude,
    required this.driverLongitude,
    required this.customerLatitude,
    required this.customerLongitude,
    required this.distanceKm,
    required this.durationMinutes,
    required this.routeGeometry,
    required this.steps,
    required this.lastUpdated,
  });

  factory RouteDisplayResponse.fromJson(Map<String, dynamic> json) {
    print('RouteDisplayResponse.fromJson - Raw JSON: $json');
    
    try {
      return RouteDisplayResponse(
        orderId: json['orderId'] ?? 0,
        status: OrderStatus.fromString(json['status'] ?? 'pending'),
        driverLatitude: (json['driverLatitude'] as num?)?.toDouble() ?? 0.0,
        driverLongitude: (json['driverLongitude'] as num?)?.toDouble() ?? 0.0,
        customerLatitude: (json['customerLatitude'] as num?)?.toDouble() ?? 0.0,
        customerLongitude: (json['customerLongitude'] as num?)?.toDouble() ?? 0.0,
        distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0.0,
        durationMinutes: json['durationMinutes'] ?? 0,
        routeGeometry: json['routeGeometry'] ?? '',
        steps: (json['steps'] as List?)
            ?.map((step) => RouteStep.fromJson(step))
            .toList() ?? [],
        lastUpdated: json['lastUpdated'] != null 
            ? DateTime.parse(json['lastUpdated'].toString())
            : DateTime.now(),
      );
    } catch (e) {
      print('Error parsing RouteDisplayResponse: $e');
      print('Problematic JSON: $json');
      rethrow;
    }
  }
}

class CancelOrderRequest {
  final int orderId;
  final String? reason;

  CancelOrderRequest({
    required this.orderId,
    this.reason,
  });

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'reason': reason,
    };
  }
}

class CancelOrderResponse {
  final int orderId;
  final OrderStatus status;
  final DateTime cancelledAt;
  final String? reason;
  final String message;

  CancelOrderResponse({
    required this.orderId,
    required this.status,
    required this.cancelledAt,
    this.reason,
    required this.message,
  });

  factory CancelOrderResponse.fromJson(Map<String, dynamic> json) {
    return CancelOrderResponse(
      orderId: json['orderId'],
      status: OrderStatus.fromString(json['status']),
      cancelledAt: DateTime.parse(json['cancelledAt']),
      reason: json['reason'],
      message: json['message'],
    );
  }
}

class OrderHistoryResponse {
  final int id;
  final OrderStatus status;
  final PaymentStatus paymentStatus;
  final PaymentMethodEnum paymentMethod;
  final double total;
  final String deliveryAddress;
  final String? driverName;
  final DateTime createdAt;
  final DateTime? confirmedAt;
  final DateTime? deliveredAt;
  final int itemCount;
  final List<OrderItemHistory> items;

  OrderHistoryResponse({
    required this.id,
    required this.status,
    required this.paymentStatus,
    required this.paymentMethod,
    required this.total,
    required this.deliveryAddress,
    this.driverName,
    required this.createdAt,
    this.confirmedAt,
    this.deliveredAt,
    required this.itemCount,
    required this.items,
  });

  factory OrderHistoryResponse.fromJson(Map<String, dynamic> json) {
    return OrderHistoryResponse(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      status: OrderStatus.fromString(json['status'].toString()),
      paymentStatus: PaymentStatus.fromString(json['paymentStatus'].toString()),
      paymentMethod: OrderResponse._parsePaymentMethodSafe(json['paymentMethod']),
      total: (json['total'] as num).toDouble(),
      deliveryAddress: json['deliveryAddress'].toString(),
      driverName: json['driverName']?.toString(),
      createdAt: DateTime.parse(json['createdAt'].toString()),
      confirmedAt: json['confirmedAt'] != null ? DateTime.parse(json['confirmedAt'].toString()) : null,
      deliveredAt: json['deliveredAt'] != null ? DateTime.parse(json['deliveredAt'].toString()) : null,
      itemCount: json['itemCount'] is int ? json['itemCount'] : int.parse(json['itemCount'].toString()),
      items: (json['items'] as List)
          .map((item) => OrderItemHistory.fromJson(item))
          .toList(),
    );
  }
  
  // Backward compatibility getter
  DateTime get date => createdAt;
}

class OrderItemHistory {
  final String name;
  final int quantity;
  final double unitPrice;
  final double totalPrice;

  OrderItemHistory({
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
  });

  factory OrderItemHistory.fromJson(Map<String, dynamic> json) {
    return OrderItemHistory(
      name: json['name'].toString(),
      quantity: json['quantity'] is int ? json['quantity'] : int.parse(json['quantity'].toString()),
      unitPrice: (json['unitPrice'] as num).toDouble(),
      totalPrice: (json['totalPrice'] as num).toDouble(),
    );
  }
}

class CustomerOrderSummary {
  final int totalOrders;
  final double totalSpent;
  final double averageOrderValue;
  final DateTime firstOrderDate;
  final DateTime lastOrderDate;
  final List<OrderHistoryResponse> orderHistory;

  CustomerOrderSummary({
    required this.totalOrders,
    required this.totalSpent,
    required this.averageOrderValue,
    required this.firstOrderDate,
    required this.lastOrderDate,
    required this.orderHistory,
  });

  factory CustomerOrderSummary.fromJson(Map<String, dynamic> json) {
    return CustomerOrderSummary(
      totalOrders: json['totalOrders'] is int ? json['totalOrders'] : int.parse(json['totalOrders'].toString()),
      totalSpent: (json['totalSpent'] as num).toDouble(),
      averageOrderValue: (json['averageOrderValue'] as num).toDouble(),
      firstOrderDate: DateTime.parse(json['firstOrderDate'].toString()),
      lastOrderDate: DateTime.parse(json['lastOrderDate'].toString()),
      orderHistory: (json['orderHistory'] as List)
          .map((order) => OrderHistoryResponse.fromJson(order))
          .toList(),
    );
  }
  
  // Backward compatibility getters
  List<OrderHistoryResponse> get recentOrders => orderHistory;
  double get totalAmount => totalSpent;
  String get favoriteCategory => "Unknown"; // Placeholder until backend provides this
}
