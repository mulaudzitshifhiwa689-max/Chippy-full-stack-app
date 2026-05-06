class AddToFavoritesRequest {
  final int menuItemId;

  AddToFavoritesRequest({
    required this.menuItemId,
  });

  Map<String, dynamic> toJson() {
    return {
      'menuItemId': menuItemId,
    };
  }
}

class RemoveFromFavoritesRequest {
  final int menuItemId;

  RemoveFromFavoritesRequest({
    required this.menuItemId,
  });

  Map<String, dynamic> toJson() {
    return {
      'menuItemId': menuItemId,
    };
  }
}

class FavoritesItemResponse {
  final int id;
  final int menuItemId;
  final String menuItemName;
  final String? menuItemDescription;
  final double menuItemPrice;
  final String? menuItemImagePath;
  final int categoryId;
  final String categoryName;
  final DateTime addedAt;

  FavoritesItemResponse({
    required this.id,
    required this.menuItemId,
    required this.menuItemName,
    this.menuItemDescription,
    required this.menuItemPrice,
    this.menuItemImagePath,
    required this.categoryId,
    required this.categoryName,
    required this.addedAt,
  });

  factory FavoritesItemResponse.fromJson(Map<String, dynamic> json) {
    return FavoritesItemResponse(
      id: json['id'],
      menuItemId: json['menuItemId'],
      menuItemName: json['menuItemName'],
      menuItemDescription: json['menuItemDescription'],
      menuItemPrice: (json['menuItemPrice'] as num).toDouble(),
      menuItemImagePath: json['menuItemImagePath'],
      categoryId: json['categoryId'],
      categoryName: json['categoryName'],
      addedAt: DateTime.parse(json['addedAt']),
    );
  }
  
  String get name => menuItemName;
  double get price => menuItemPrice;
}

class FavoritesResponse {
  final List<FavoritesItemResponse> items;
  final int totalCount;

  FavoritesResponse({
    required this.items,
    required this.totalCount,
  });

  factory FavoritesResponse.fromJson(Map<String, dynamic> json) {
    return FavoritesResponse(
      items: (json['items'] as List)
          .map((item) => FavoritesItemResponse.fromJson(item))
          .toList(),
      totalCount: json['totalCount'],
    );
  }
}

class FavoritesStatusResponse {
  final int menuItemId;
  final bool isFavorites;

  FavoritesStatusResponse({
    required this.menuItemId,
    required this.isFavorites,
  });
  
  bool get isFavourite => isFavorites;

  factory FavoritesStatusResponse.fromJson(Map<String, dynamic> json) {
    return FavoritesStatusResponse(
      menuItemId: json['menuItemId'],
      isFavorites: json['isFavorites'] ?? false,
    );
  }
}
