import 'package:flutter/foundation.dart';
import '../models/menu_models.dart';
import '../services/api_service.dart';
import '../models/auth_models.dart';
import 'dart:async';

class CartProvider with ChangeNotifier {
  final Map<int, CartItemResponse> _cartItems = {};
  bool _isLoading = false;
  String? _error;
  
  List<CartItemResponse> get cartItems => _cartItems.values.toList();
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  int get totalItems {
    return _cartItems.values.fold(0, (sum, item) => sum + item.quantity);
  }
  
  int get totalAmountItems => totalItems;

  Future<bool> addToCart(int menuItemId, {int quantity = 1}) async {
    print('Cart: Adding $quantity of menuItemId $menuItemId to cart');
    
    if (!AuthService.isAuthenticated) {
      print('Cart: User not authenticated, cannot add to cart');
      _error = 'Please log in to add items to cart';
      notifyListeners();
      return false;
    }
    
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      final success = await ApiService.addToCart(
        AddToCartRequest(menuItemId: menuItemId, quantity: quantity),
      );
      
      if (success) {
        print('Cart: Successfully added item, refreshing cart');
        // Refresh cart from API to get updated data
        await _loadCart();
      } else {
        print('Cart: Failed to add item to cart');
      }
      
      _isLoading = false;
      notifyListeners();
      return success;
    } catch (e) {
      print('Cart: Exception adding to cart - $e');
      _isLoading = false;
      _error = 'Failed to add item to cart: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> removeFromCart(int cartItemId) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final success = await ApiService.removeFromCart(cartItemId);
      
      if (success) {
        // Refresh cart from API to get updated data
        await _loadCart();
      }
      
      _isLoading = false;
      notifyListeners();
      return success;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateQuantity(int cartItemId, int quantity) async {
    if (quantity <= 0) {
      return await removeFromCart(cartItemId);
    }
    
    _isLoading = true;
    notifyListeners();
    
    try {
      final success = await ApiService.updateCartItem(
        cartItemId,
        UpdateCartItemRequest(quantity: quantity),
      );
      
      if (success) {
        // Refresh cart from API to get updated data
        await _loadCart();
      }
      
      _isLoading = false;
      notifyListeners();
      return success;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> clearCart() async {
    print('Cart: clearCart called');
    _isLoading = true;
    notifyListeners();
    
    try {
      print('Cart: Calling API to clear cart');
      final success = await ApiService.clearCart();
      print('Cart: API clearCart returned: $success');
      
      if (success) {
        print('Cart: API clear successful, clearing local cart items');
        _cartItems.clear();
        _error = null;
        print('Cart: Local cart cleared, ${_cartItems.length} items remaining');
      } else {
        print('Cart: API clear failed, but clearing local cart anyway');
        _cartItems.clear();
        _error = null;
      }
      
      _isLoading = false;
      notifyListeners();
      return success;
    } catch (e) {
      print('Cart: Exception during clearCart - $e');
      // Even if API fails, clear local cart
      _cartItems.clear();
      _error = null;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  bool get isEmpty => _cartItems.isEmpty;


  int getItemQuantity(int menuItemId) {
    // Find cart item by menu item ID
    try {
      final cartItem = _cartItems.values.firstWhere(
        (item) => item.menuItemId == menuItemId,
      );
      print('Cart: Found quantity ${cartItem.quantity} for menuItemId $menuItemId');
      return cartItem.quantity;
    } catch (e) {
      print('Cart: No cart item found for menuItemId $menuItemId');
      return 0;
    }
  }

  int? getCartItemId(int menuItemId) {
    // Find cart item ID by menu item ID
    try {
      final cartItem = _cartItems.values.firstWhere(
        (item) => item.menuItemId == menuItemId,
      );
      print('Cart: Found cart item ID ${cartItem.id} for menuItemId $menuItemId');
      return cartItem.id;
    } catch (e) {
      print('Cart: No cart item ID found for menuItemId $menuItemId');
      return null;
    }
  }

  Future<void> increaseQuantity(int menuItemId) async {
    print('Cart: Increasing quantity for menuItemId $menuItemId');
    
    if (!AuthService.isAuthenticated) {
      print('Cart: User not authenticated, cannot increase quantity');
      return;
    }
    
    final currentQuantity = getItemQuantity(menuItemId);
    print('Cart: Current quantity: $currentQuantity');
    
    if (currentQuantity == 0) {
      print('Cart: Adding first item to cart');
      // Add first item to cart
      await addToCart(menuItemId, quantity: 1);
    } else {
      print('Cart: Increasing existing item quantity');
      // Find cart item ID and update quantity
      final cartItemId = getCartItemId(menuItemId);
      if (cartItemId != null) {
        print('Cart: Updating cart item $cartItemId to quantity ${currentQuantity + 1}');
        await updateQuantity(cartItemId, currentQuantity + 1);
      }
    }
  }

  Future<void> decreaseQuantity(int menuItemId) async {
    print('Cart: Decreasing quantity for menuItemId $menuItemId');
    
    if (!AuthService.isAuthenticated) {
      print('Cart: User not authenticated, cannot decrease quantity');
      return;
    }
    
    final cartItemId = getCartItemId(menuItemId);
    if (cartItemId != null) {
      final currentQuantity = getItemQuantity(menuItemId);
      print('Cart: Current quantity: $currentQuantity');
      if (currentQuantity > 1) {
        print('Cart: Decreasing quantity to ${currentQuantity - 1}');
        await updateQuantity(cartItemId, currentQuantity - 1);
      } else {
        print('Cart: Removing item from cart');
        await removeFromCart(cartItemId);
      }
    } else {
      print('Cart: Item not in cart, cannot decrease');
    }
  }

  double get totalAmount {
    return _cartItems.values.fold(0.0, (sum, item) => sum + item.totalPrice);
  }

  // Initialize cart data from backend
  Future<void> _loadCart() async {
    // Don't load cart if not authenticated
    print('Cart: _loadCart called. AuthService.isAuthenticated: ${AuthService.isAuthenticated}');
    print('Cart: AuthService.token: ${AuthService.token != null ? "present" : "null"}');
    
    if (!AuthService.isAuthenticated) {
      print('Cart: User not authenticated, skipping cart load');
      _error = null; // Clear error when not authenticated instead of setting error
      _isLoading = false;
      _cartItems.clear(); // Clear cart items when not authenticated
      notifyListeners();
      return;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      print('Cart: Loading cart for authenticated user');
      final cartData = await ApiService.getCart();
      _cartItems.clear();
      
      for (var item in cartData.items) {
        _cartItems[item.id] = item;
        print('Cart: Loaded cart item ${item.id} for menuItemId ${item.menuItemId} with quantity ${item.quantity}');
      }
      
      _error = null;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      print('Cart: Error loading cart - $e');
      
      // If it's an auth error, clear the cart and show a more user-friendly message
      if (e.toString().contains('Unauthorized') || e.toString().contains('401')) {
        _error = 'Please login to view your cart';
        AuthService.clearAuth();
      } else {
        _error = 'Failed to load cart: $e';
      }
      
      _isLoading = false;
      notifyListeners();
    }
  }

  // Public method to refresh cart
  Future<void> refreshCart() async {
    await _loadCart();
  }

  // Initialize cart when user logs in
  Future<void> initializeCart() async {
    print('Cart: Initializing cart after login');
    await _loadCart();
  }

  // Debug method to manually test cart loading
  Future<void> debugLoadCart() async {
    print('Cart: DEBUG - Manual cart load triggered');
    await _loadCart();
  }

  // Keep the original method for backward compatibility
  Future<bool> addToCartAPICall(int menuItemId, {int quantity = 1}) async {
    return await addToCart(menuItemId, quantity: quantity);
  }
}
