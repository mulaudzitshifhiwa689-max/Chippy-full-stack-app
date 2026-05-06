enum ReviewType {
  restaurant,
  driver,
  menuItem,
  delivery;

  static ReviewType fromString(String type) {
    switch (type.toLowerCase()) {
      case 'restaurant':
        return ReviewType.restaurant;
      case 'driver':
        return ReviewType.driver;
      case 'menuitem':
      case 'menu_item':
        return ReviewType.menuItem;
      case 'delivery':
        return ReviewType.delivery;
      default:
        return ReviewType.restaurant;
    }
  }

  String get value {
    switch (this) {
      case ReviewType.restaurant:
        return 'Restaurant';
      case ReviewType.driver:
        return 'Driver';
      case ReviewType.menuItem:
        return 'MenuItem';
      case ReviewType.delivery:
        return 'Delivery';
    }
  }
}

class CreateReviewRequest {
  final ReviewType type;
  final int? orderId;
  final int? menuItemId;
  final String? revieweeId;
  final int rating;
  final String? comment;
  final bool? foodQuality;
  final bool? deliverySpeed;
  final bool? communication;

  CreateReviewRequest({
    required this.type,
    this.orderId,
    this.menuItemId,
    this.revieweeId,
    required this.rating,
    this.comment,
    this.foodQuality,
    this.deliverySpeed,
    this.communication,
  });

  Map<String, dynamic> toJson() {
    return {
      'type': type.value,
      'orderId': orderId,
      'menuItemId': menuItemId,
      'revieweeId': revieweeId,
      'rating': rating,
      'comment': comment,
      'foodQuality': foodQuality,
      'deliverySpeed': deliverySpeed,
      'communication': communication,
    };
  }
}

class ReviewResponse {
  final int id;
  final String reviewerId;
  final String reviewerName;
  final String reviewerProfileImage;
  final int? orderId;
  final int? menuItemId;
  final String? menuItemName;
  final String? revieweeId;
  final String? revieweeName;
  final ReviewType type;
  final int rating;
  final String? comment;
  final bool? foodQuality;
  final bool? deliverySpeed;
  final bool? communication;
  final DateTime createdAt;
  final DateTime? updatedAt;

  ReviewResponse({
    required this.id,
    required this.reviewerId,
    required this.reviewerName,
    required this.reviewerProfileImage,
    this.orderId,
    this.menuItemId,
    this.menuItemName,
    this.revieweeId,
    this.revieweeName,
    required this.type,
    required this.rating,
    this.comment,
    this.foodQuality,
    this.deliverySpeed,
    this.communication,
    required this.createdAt,
    this.updatedAt,
  });

  factory ReviewResponse.fromJson(Map<String, dynamic> json) {
    return ReviewResponse(
      id: json['id'],
      reviewerId: json['reviewerId'],
      reviewerName: json['reviewerName'],
      reviewerProfileImage: json['reviewerProfileImage'] ?? '',
      orderId: json['orderId'],
      menuItemId: json['menuItemId'],
      menuItemName: json['menuItemName'],
      revieweeId: json['revieweeId'],
      revieweeName: json['revieweeName'],
      type: ReviewType.fromString(json['type']),
      rating: json['rating'],
      comment: json['comment'],
      foodQuality: json['foodQuality'],
      deliverySpeed: json['deliverySpeed'],
      communication: json['communication'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : null,
    );
  }
}

class ReviewSummaryResponse {
  final int totalReviews;
  final double averageRating;
  final Map<int, int> ratingDistribution;
  final double? averageFoodQuality;
  final double? averageDeliverySpeed;
  final double? averageCommunication;

  ReviewSummaryResponse({
    required this.totalReviews,
    required this.averageRating,
    required this.ratingDistribution,
    this.averageFoodQuality,
    this.averageDeliverySpeed,
    this.averageCommunication,
  });

  factory ReviewSummaryResponse.fromJson(Map<String, dynamic> json) {
    return ReviewSummaryResponse(
      totalReviews: json['totalReviews'],
      averageRating: (json['averageRating'] as num).toDouble(),
      ratingDistribution: (json['ratingDistribution'] as Map<String, dynamic>).map(
        (key, value) => MapEntry(int.parse(key), value as int),
      ),
      averageFoodQuality: json['averageFoodQuality']?.toDouble(),
      averageDeliverySpeed: json['averageDeliverySpeed']?.toDouble(),
      averageCommunication: json['averageCommunication']?.toDouble(),
    );
  }
}

class UpdateReviewRequest {
  final int rating;
  final String? comment;
  final bool? foodQuality;
  final bool? deliverySpeed;
  final bool? communication;

  UpdateReviewRequest({
    required this.rating,
    this.comment,
    this.foodQuality,
    this.deliverySpeed,
    this.communication,
  });

  Map<String, dynamic> toJson() {
    return {
      'rating': rating,
      'comment': comment,
      'foodQuality': foodQuality,
      'deliverySpeed': deliverySpeed,
      'communication': communication,
    };
  }
}
