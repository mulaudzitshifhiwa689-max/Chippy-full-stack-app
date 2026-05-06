
class CategoryResponse {
  final int id;
  final String name;
  final String? description;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final int itemCount;

  CategoryResponse({
    required this.id,
    required this.name,
    this.description,
    required this.createdAt,
    this.updatedAt,
    required this.itemCount,
  });

  factory CategoryResponse.fromJson(Map<String, dynamic> json) {
    return CategoryResponse(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      description: json['description'],
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      updatedAt: json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt']?.toString() ?? '') : null,
      itemCount: json['itemCount'] ?? 0,
    );
  }
}

class MenuItemResponse {
  final int id;
  final String name;
  final String? description;
  final double price;
  final String? imagePath;
  final ItemStatus status;
  final int categoryId;
  final String categoryName;
  final DateTime createdAt;
  final DateTime? updatedAt;

  MenuItemResponse({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    this.imagePath,
    required this.status,
    required this.categoryId,
    required this.categoryName,
    required this.createdAt,
    this.updatedAt,
  });

  factory MenuItemResponse.fromJson(Map<String, dynamic> json) {
    return MenuItemResponse(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      description: json['description'],
      price: double.tryParse(json['price']?.toString() ?? '0') ?? 0.0,
      imagePath: json['imagePath'],
      status: ItemStatus.fromString(json['status']?.toString() ?? 'Available'),
      categoryId: json['categoryId'] ?? 0,
      categoryName: json['categoryName'] ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      updatedAt: json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt']?.toString() ?? '') : null,
    );
  }
}

enum ItemStatus {
  available,
  unavailable;

  static ItemStatus fromString(String status) {
    switch (status.toLowerCase()) {
      case 'available':
        return ItemStatus.available;
      case 'unavailable':
        return ItemStatus.unavailable;
      default:
        return ItemStatus.available;
    }
  }

  String get value {
    switch (this) {
      case ItemStatus.available:
        return 'Available';
      case ItemStatus.unavailable:
        return 'Unavailable';
    }
  }
}

class CategoryWithItemsResponse {
  final int id;
  final String name;
  final String? description;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final int itemCount;
  final List<MenuItemResponse> items;

  CategoryWithItemsResponse({
    required this.id,
    required this.name,
    this.description,
    required this.createdAt,
    this.updatedAt,
    required this.itemCount,
    required this.items,
  });

  factory CategoryWithItemsResponse.fromJson(Map<String, dynamic> json) {
    return CategoryWithItemsResponse(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      description: json['description'],
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      updatedAt: json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt']?.toString() ?? '') : null,
      itemCount: json['itemCount'] ?? 0,
      items: (json['items'] as List?)
          ?.map((item) => MenuItemResponse.fromJson(item))
          .toList() ?? [],
    );
  }
}

class EnhancedMenuResponse {
  final List<CategoryWithItemsResponse> categories;

  EnhancedMenuResponse({
    required this.categories,
  });

  factory EnhancedMenuResponse.fromJson(Map<String, dynamic> json) {
    return EnhancedMenuResponse(
      categories: (json['categories'] as List)
          .map((category) => CategoryWithItemsResponse.fromJson(category))
          .toList(),
    );
  }
}

class MenuWithCategoriesResponse {
  final List<CategoryResponse> categories;
  final List<MenuItemResponse> items;

  MenuWithCategoriesResponse({
    required this.categories,
    required this.items,
  });

  factory MenuWithCategoriesResponse.fromJson(Map<String, dynamic> json) {
    return MenuWithCategoriesResponse(
      categories: (json['categories'] as List?)
          ?.map((category) => CategoryResponse.fromJson(category))
          .toList() ?? [],
      items: (json['items'] as List?)
          ?.map((item) => MenuItemResponse.fromJson(item))
          .toList() ?? [],
    );
  }
}

class AddToCartRequest {
  final int menuItemId;
  int quantity;

  AddToCartRequest({
    required this.menuItemId,
    this.quantity = 1,
  });

  Map<String, dynamic> toJson() {
    return {
      'menuItemId': menuItemId,
      'quantity': quantity,
    };
  }
}

class UpdateCartItemRequest {
  final int quantity;

  UpdateCartItemRequest({
    required this.quantity,
  });

  Map<String, dynamic> toJson() {
    return {
      'quantity': quantity,
    };
  }
}

class CartItemResponse {
  final int id;
  final int menuItemId;
  final String menuItemName;
  final String? menuItemImagePath;
  final double unitPrice;
  final int quantity;
  final double totalPrice;
  final DateTime createdAt;

  CartItemResponse({
    required this.id,
    required this.menuItemId,
    required this.menuItemName,
    this.menuItemImagePath,
    required this.unitPrice,
    required this.quantity,
    required this.totalPrice,
    required this.createdAt,
  });

  factory CartItemResponse.fromJson(Map<String, dynamic> json) {
    return CartItemResponse(
      id: json['id'],
      menuItemId: json['menuItemId'],
      menuItemName: json['menuItemName'],
      menuItemImagePath: json['menuItemImagePath'],
      unitPrice: (json['unitPrice'] as num).toDouble(),
      quantity: json['quantity'],
      totalPrice: (json['totalPrice'] as num).toDouble(),
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

class CartResponse {
  final int cartId;
  final List<CartItemResponse> items;
  final double subtotal;
  final double deliveryFee;
  final double total;
  final int totalItems;
  final DateTime createdAt;
  final DateTime? updatedAt;

  CartResponse({
    required this.cartId,
    required this.items,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.totalItems,
    required this.createdAt,
    this.updatedAt,
  });

  factory CartResponse.fromJson(Map<String, dynamic> json) {
    return CartResponse(
      cartId: json['cartId'],
      items: (json['items'] as List)
          .map((item) => CartItemResponse.fromJson(item))
          .toList(),
      subtotal: (json['subtotal'] as num).toDouble(),
      deliveryFee: (json['deliveryFee'] as num).toDouble(),
      total: (json['total'] as num).toDouble(),
      totalItems: json['totalItems'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : null,
    );
  }
}

class CartSummaryResponse {
  final int totalItems;
  final double subtotal;
  final double deliveryFee;
  final double total;

  CartSummaryResponse({
    required this.totalItems,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
  });

  factory CartSummaryResponse.fromJson(Map<String, dynamic> json) {
    return CartSummaryResponse(
      totalItems: json['totalItems'],
      subtotal: (json['subtotal'] as num).toDouble(),
      deliveryFee: (json['deliveryFee'] as num).toDouble(),
      total: (json['total'] as num).toDouble(),
    );
  }
}

class CreateMenuItemRequest {
  final String name;
  final String? description;
  final double price;
  final int categoryId;
  final ItemStatus status;
  final String? imagePath; // For file upload

  CreateMenuItemRequest({
    required this.name,
    this.description,
    required this.price,
    required this.categoryId,
    required this.status,
    this.imagePath,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'categoryId': categoryId,
      'status': status.value,
    };
  }
}

class UpdateMenuItemRequest {
  final String name;
  final String? description;
  final double price;
  final int categoryId;
  final ItemStatus status;
  final String? imagePath;

  UpdateMenuItemRequest({
    required this.name,
    this.description,
    required this.price,
    required this.categoryId,
    required this.status,
    this.imagePath,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'categoryId': categoryId,
      'status': status.value,
    };
  }
}

class CreateCategoryRequest {
  final String name;
  final String? description;

  CreateCategoryRequest({
    required this.name,
    this.description,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
    };
  }
}

class UpdateCategoryRequest {
  final String name;
  final String? description;

  UpdateCategoryRequest({
    required this.name,
    this.description,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
    };
  }
}