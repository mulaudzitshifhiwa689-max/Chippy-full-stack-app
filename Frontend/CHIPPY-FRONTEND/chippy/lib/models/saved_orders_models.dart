class SaveOrderRequest {
  final int originalOrderId;
  final String name;
  final String? notes;

  SaveOrderRequest({
    required this.originalOrderId,
    required this.name,
    this.notes,
  });

  Map<String, dynamic> toJson() {
    return {
      'originalOrderId': originalOrderId,
      'name': name,
      'notes': notes,
    };
  }
}

class SavedOrderResponse {
  final int id;
  final String userId;
  final int originalOrderId;
  final String name;
  final String? notes;
  final DateTime createdAt;
  final DateTime lastUsedAt;
  final int useCount;
  final String orderDate;
  final double total;
  final List<String> itemNames;

  SavedOrderResponse({
    required this.id,
    required this.userId,
    required this.originalOrderId,
    required this.name,
    this.notes,
    required this.createdAt,
    required this.lastUsedAt,
    required this.useCount,
    required this.orderDate,
    required this.total,
    required this.itemNames,
  });

  factory SavedOrderResponse.fromJson(Map<String, dynamic> json) {
    return SavedOrderResponse(
      id: json['id'],
      userId: json['userId'],
      originalOrderId: json['originalOrderId'],
      name: json['name'],
      notes: json['notes'],
      createdAt: DateTime.parse(json['createdAt']),
      lastUsedAt: DateTime.parse(json['lastUsedAt']),
      useCount: json['useCount'],
      orderDate: json['orderDate'],
      total: (json['total'] as num).toDouble(),
      itemNames: (json['itemNames'] as List).cast<String>(),
    );
  }
}

class ReorderFromSavedRequest {
  final int savedOrderId;
  final String deliveryAddress;
  final String? deliveryInstructions;
  final double customerLatitude;
  final double customerLongitude;

  ReorderFromSavedRequest({
    required this.savedOrderId,
    required this.deliveryAddress,
    this.deliveryInstructions,
    required this.customerLatitude,
    required this.customerLongitude,
  });

  Map<String, dynamic> toJson() {
    return {
      'savedOrderId': savedOrderId,
      'deliveryAddress': deliveryAddress,
      'deliveryInstructions': deliveryInstructions,
      'customerLatitude': customerLatitude,
      'customerLongitude': customerLongitude,
    };
  }
}

class UpdateSavedOrderRequest {
  final String name;
  final String? notes;

  UpdateSavedOrderRequest({
    required this.name,
    this.notes,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'notes': notes,
    };
  }
}
