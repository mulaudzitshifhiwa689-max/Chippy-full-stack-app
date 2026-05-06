import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../models/auth_models.dart';
import '../models/menu_models.dart';
import '../models/order_models.dart';
import '../models/profile_models.dart';
import '../models/favorites_models.dart';
import '../models/driver_models.dart';
import '../models/chef_models.dart';
import '../models/admin_models.dart';
import '../models/chat_models.dart';
import '../models/review_models.dart';
import '../models/saved_orders_models.dart';
import '../models/address_models.dart';
import '../models/delivery_photos_models.dart';

class ApiService {
  // Platform-specific base URLs - automatically detects platform
  static String get baseUrl {
    if (kIsWeb) {
      // For web (Chrome, Edge, Firefox, etc.)
      print('🌐 Using Web API URL: http://localhost:5142/api');
      return 'http://localhost:5142/api';
    } else if (Platform.isAndroid) {
      // For Android emulator - use 10.0.2.2 which maps to host machine's localhost
      print('📱 Using Android Emulator API URL: http://10.0.2.2:5142/api');
      return 'http://10.0.2.2:5142/api';
    } else {
      // For other platforms (iOS, desktop, etc.) - use localhost
      print('💻 Using Desktop API URL: http://localhost:5142/api');
      return 'http://localhost:5142/api';
    }
  }
  static final Dio _dio = Dio();

  // Helper method to get headers with authentication
  static Map<String, String> _getHeaders({bool includeAuth = true}) {
    if (includeAuth && AuthService.token != null) {
      return {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${AuthService.token}',
      };
    }
    return {
    'Content-Type': 'application/json',
    };
  }

  // Helper method to handle HTTP responses
  static dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) {
        return null;
      }
      return json.decode(response.body);
    } else {
      // Handle error responses safely
      String errorMessage = 'Request failed with status ${response.statusCode}';
      
      if (response.body.isNotEmpty) {
        try {
          final errorData = json.decode(response.body);
          errorMessage = errorData['message'] ?? errorMessage;
        } catch (e) {
          // If response body is not valid JSON, use the raw body or default message
          errorMessage = response.body.length < 100 ? response.body : errorMessage;
          print('API Error - Non-JSON response body: ${response.body}');
        }
      }
      
      // Add specific handling for common HTTP status codes
      if (response.statusCode == 401) {
        print('API: 401 Unauthorized response received');
        print('API: Current token exists: ${AuthService.token != null}');
        print('API: Request URL: ${response.request?.url}');
        errorMessage = 'Unauthorized - Please login again';
        // Only clear auth if we actually have a token (prevents clearing on initial load)
        if (AuthService.token != null) {
          print('API: Clearing auth due to 401 response');
          AuthService.clearAuth();
        }
      } else if (response.statusCode == 403) {
        errorMessage = 'Access denied - Insufficient permissions';
      } else if (response.statusCode == 500) {
        errorMessage = 'Server error - Please try again later';
      }
      
      throw Exception(errorMessage);
    }
  }

  // ==================== AUTH ENDPOINTS ====================
  
  static Future<LoginResponse> login(LoginRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: _getHeaders(includeAuth: false),
      body: json.encode(request.toJson()),
    );
    
    final data = _handleResponse(response);
    return LoginResponse.fromJson(data);
  }

  static Future<Map<String, dynamic>> register(RegisterRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: _getHeaders(includeAuth: false),
      body: json.encode(request.toJson()),
    );
    
    return _handleResponse(response);
  }

  static Future<Map<String, dynamic>> sendVerificationCode(SendVerificationCodeRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/send-verification'),
      headers: _getHeaders(includeAuth: false),
      body: json.encode(request.toJson()),
    );
    
    return _handleResponse(response);
  }

  static Future<VerificationResponse> verifyPhone(VerifyPhoneRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/verify-phone'),
      headers: _getHeaders(includeAuth: false),
      body: json.encode(request.toJson()),
    );
    
    final data = _handleResponse(response);
    return VerificationResponse.fromJson(data);
  }

  // ==================== MENU ENDPOINTS ====================
  
  static Future<EnhancedMenuResponse> getMenu() async {
    final response = await http.get(
      Uri.parse('$baseUrl/customer/menu'),
      headers: _getHeaders(),
    );

    final data = _handleResponse(response);
    return EnhancedMenuResponse.fromJson(data);
  }

  static Future<MenuWithCategoriesResponse> getPublicMenu() async {
    final response = await http.get(
      Uri.parse('$baseUrl/menu'),
      headers: _getHeaders(includeAuth: false),
    );
    
    final data = _handleResponse(response);
    return MenuWithCategoriesResponse.fromJson(data);
  }

  static Future<List<CategoryResponse>> getCategories() async {
    final response = await http.get(
      Uri.parse('$baseUrl/menu/categories'),
      headers: _getHeaders(includeAuth: false),
    );
    
    final data = _handleResponse(response);
    return (data['categories'] as List)
        .map((category) => CategoryResponse.fromJson(category))
        .toList();
  }

  static Future<List<MenuItemResponse>> getMenuItems() async {
    final response = await http.get(
      Uri.parse('$baseUrl/menu/items'),
      headers: _getHeaders(includeAuth: false),
    );
    
    final data = _handleResponse(response);
    return (data['items'] as List)
        .map((item) => MenuItemResponse.fromJson(item))
        .toList();
  }

  static Future<MenuItemResponse> getMenuItem(int id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/menu/items/$id'),
      headers: _getHeaders(includeAuth: false),
    );
    
    final data = _handleResponse(response);
    return MenuItemResponse.fromJson(data);
  }

  // ==================== CART ENDPOINTS ====================
  
  static Future<CartResponse> getCart() async {
    print('Cart API: Making request to $baseUrl/customer/cart');
    print('Cart API: Token present: ${AuthService.token != null ? "Yes" : "No"}');
    
    final response = await http.get(
      Uri.parse('$baseUrl/customer/cart'),
      headers: _getHeaders(),
    );
    
    print('Cart API: Response status: ${response.statusCode}');
    print('Cart API: Response body length: ${response.body.length}');
    
    final data = _handleResponse(response);
    return CartResponse.fromJson(data);
  }

  static Future<bool> addToCart(AddToCartRequest request) async {
      final response = await http.post(
        Uri.parse('$baseUrl/customer/cart/add'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    return response.statusCode == 200;
  }

  static Future<bool> updateCartItem(int cartItemId, UpdateCartItemRequest request) async {
    final response = await http.put(
      Uri.parse('$baseUrl/customer/cart/items/$cartItemId'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    return response.statusCode == 200;
  }

  static Future<bool> removeFromCart(int cartItemId) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/customer/cart/items/$cartItemId'),
      headers: _getHeaders(),
    );
    
    return response.statusCode == 200;
  }

  static Future<bool> clearCart() async {
    final response = await http.delete(
      Uri.parse('$baseUrl/customer/cart'),
      headers: _getHeaders(),
    );
    
    return response.statusCode == 200;
  }

  static Future<CartSummaryResponse> getCartSummary() async {
    final response = await http.get(
      Uri.parse('$baseUrl/customer/cart/summary'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return CartSummaryResponse.fromJson(data);
  }

  // ==================== FAVORITES ENDPOINTS ====================
  
  static Future<FavoritesResponse> getFavorites() async {
    final response = await http.get(
      Uri.parse('$baseUrl/customer/favorites'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return FavoritesResponse.fromJson(data);
  }

  static Future<bool> addToFavorites(AddToFavoritesRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/customer/favorites/add'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    return response.statusCode == 200;
  }

  static Future<bool> removeFromFavorites(RemoveFromFavoritesRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/customer/favorites/remove'),
      headers: _getHeaders(),
        body: json.encode(request.toJson()),
      );

    return response.statusCode != 200;
  }

  static Future<FavoritesStatusResponse> getFavoriteStatus(int menuItemId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/customer/favorites/status/$menuItemId'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return FavoritesStatusResponse.fromJson(data);
  }

  static Future<FavoritesStatusResponse> getFavoritesStatus(int menuItemId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/customer/favorites/status/$menuItemId'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return FavoritesStatusResponse.fromJson(data);
  }

  // ==================== ADDRESS ENDPOINTS ====================
  
  static Future<AddressValidationResponse> validateAddress(AddressValidationRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/customer/validate-address'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    final data = _handleResponse(response);
    return AddressValidationResponse.fromJson(data);
  }

  static Future<AddressSuggestionResponse> getAddressSuggestions(AddressSuggestionRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/customer/address-suggestions'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    final data = _handleResponse(response);
    return AddressSuggestionResponse.fromJson(data);
  }

  // ==================== ORDER ENDPOINTS ====================
  
  static Future<OrderResponse> createOrder(CreateOrderRequest request) async {
    print('Order API: Creating order with request: ${request.toJson()}');
    
    final response = await http.post(
      Uri.parse('$baseUrl/customer/create-order'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    print('Order API: Response status: ${response.statusCode}');
    print('Order API: Response body: ${response.body}');
    
    final data = _handleResponse(response);
    print('Order API: Parsed data: $data');
    
    final order = OrderResponse.fromJson(data);
    print('Order API: Created OrderResponse with ID: ${order.id}');
    
    return order;
  }

  static Future<OrderConfirmationResponse> confirmOrder(OrderConfirmationRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/customer/orders/confirm'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    final data = _handleResponse(response);
    return OrderConfirmationResponse.fromJson(data);
  }

  static Future<OrderResponse> getOrder(int id) async {
    print('Order API: Getting order details for ID: $id');
    
    final response = await http.get(
      Uri.parse('$baseUrl/customer/orders/$id'),
      headers: _getHeaders(),
    );
    
    print('Order API: Response status: ${response.statusCode}');
    print('Order API: Response body: ${response.body}');
    
    final data = _handleResponse(response);
    print('Order API: Parsed data keys: ${data.keys.toList()}');
    print('Order API: Order items: ${data['orderItems']}');
    
    final order = OrderResponse.fromJson(data);
    print('Order API: Created OrderResponse successfully');
    
    return order;
  }

  static Future<List<OrderResponse>> getCustomerOrders() async {
    final response = await http.get(
      Uri.parse('$baseUrl/customer/orders'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return (data as List).map((order) => OrderResponse.fromJson(order)).toList();
  }

  static Future<CancelOrderResponse> cancelOrder(int id, CancelOrderRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/customer/orders/$id/cancel'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    final data = _handleResponse(response);
    return CancelOrderResponse.fromJson(data);
  }

  static Future<DeliveryTrackingResponse> trackDelivery(int id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/customer/orders/$id/tracking'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return DeliveryTrackingResponse.fromJson(data);
  }

  static Future<RouteDisplayResponse> getDeliveryRoute(int id) async {
    print('API: Getting delivery route for order $id');
    
    final response = await http.get(
      Uri.parse('$baseUrl/customer/orders/$id/route'),
      headers: _getHeaders(),
    );
    
    print('API: Route response status: ${response.statusCode}');
    print('API: Route response body: ${response.body}');
    
    final data = _handleResponse(response);
    print('API: Parsed route data: $data');
    
    return RouteDisplayResponse.fromJson(data);
  }

  static Future<Map<String, dynamic>> getOrderHistory({int page = 1, int pageSize = 20}) async {
    final response = await http.get(
      Uri.parse('$baseUrl/customer/orders/history?page=$page&pageSize=$pageSize'),
      headers: _getHeaders(),
    );
    
    return _handleResponse(response);
  }

  static Future<CustomerOrderSummary> getCustomerOrderSummary() async {
    final response = await http.get(
      Uri.parse('$baseUrl/customer/orders/summary'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return CustomerOrderSummary.fromJson(data);
  }

  // ==================== PROFILE ENDPOINTS ====================
  
  static Future<ProfileResponse> getProfile() async {
    final response = await http.get(
      Uri.parse('$baseUrl/profile'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return ProfileResponse.fromJson(data);
  }

  static Future<bool> updateProfile(ProfileUpdateRequest request) async {
    final response = await http.put(
      Uri.parse('$baseUrl/profile'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    return response.statusCode == 204;
  }

  static Future<String> uploadProfilePhoto(File photoFile) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(photoFile.path),
    });

    final response = await _dio.post(
      '$baseUrl/profile/photo',
      data: formData,
      options: Options(
        headers: {
          'Authorization': 'Bearer ${AuthService.token}',
        },
      ),
    );

    if (response.statusCode == 200) {
      return response.data['imagePath'];
    } else {
      throw Exception('Failed to upload profile photo');
    }
  }

  // ==================== DRIVER ENDPOINTS ====================
  
  static Future<List<DriverOrderResponse>> getReadyOrders() async {
    final response = await http.get(
      Uri.parse('$baseUrl/driver/orders/ready'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return (data as List).map((order) => DriverOrderResponse.fromJson(order)).toList();
  }

  static Future<List<DriverOrderResponse>> getMyOrders() async {
    final response = await http.get(
      Uri.parse('$baseUrl/driver/orders/my-orders'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return (data as List).map((order) => DriverOrderResponse.fromJson(order)).toList();
  }

  static Future<DriverOrderResponse> acceptOrder(AcceptOrderRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/driver/orders/accept'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    final data = _handleResponse(response);
    return DriverOrderResponse.fromJson(data);
  }

  static Future<Map<String, dynamic>> acceptMultipleOrders(AcceptMultipleOrdersRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/driver/orders/accept-multiple'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    return _handleResponse(response);
  }

  static Future<DriverLocationResponse> updateLocation(int orderId, UpdateDriverLocationRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/driver/orders/$orderId/location'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    final data = _handleResponse(response);
    return DriverLocationResponse.fromJson(data);
  }

  static Future<DriverDeliveryResponse> markOrderDelivered(int orderId, MarkOrderDeliveredRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/driver/orders/$orderId/delivered'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    final data = _handleResponse(response);
    return DriverDeliveryResponse.fromJson(data);
  }

  static Future<DriverOrderResponse> getDriverOrder(int id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/driver/orders/$id'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return DriverOrderResponse.fromJson(data);
  }

  static Future<DriverProfileResponse> getDriverProfile() async {
    final response = await http.get(
      Uri.parse('$baseUrl/delivery/profile'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return DriverProfileResponse.fromJson(data);
  }

  static Future<DriverStatusResponse> getDriverStatus() async {
    final response = await http.get(
      Uri.parse('$baseUrl/delivery/status'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return DriverStatusResponse.fromJson(data);
  }

  static Future<Map<String, dynamic>> updateDriverStatus(UpdateDeliveryStatusRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/delivery/status'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    return _handleResponse(response);
  }

  // ==================== CHEF ENDPOINTS ====================
  
  static Future<List<ChefOrderResponse>> getAllOrders() async {
    final response = await http.get(
      Uri.parse('$baseUrl/chef/orders'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return (data as List).map((order) => ChefOrderResponse.fromJson(order)).toList();
  }

  static Future<List<ChefOrderResponse>> getPendingOrders() async {
    final response = await http.get(
      Uri.parse('$baseUrl/chef/orders/pending'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return (data as List).map((order) => ChefOrderResponse.fromJson(order)).toList();
  }

  static Future<OrderStatusUpdateResponse> updateOrderStatus(int id, UpdateOrderStatusRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/chef/orders/$id/status'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    final data = _handleResponse(response);
    return OrderStatusUpdateResponse.fromJson(data);
  }

  static Future<ChefOrderResponse> getChefOrder(int id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/chef/orders/$id'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return ChefOrderResponse.fromJson(data);
  }

  // ==================== ADMIN ENDPOINTS ====================
  
  static Future<List<UserManagementResponse>> getAllUsers() async {
      final response = await http.get(
      Uri.parse('$baseUrl/admin/users'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return (data as List).map((user) => UserManagementResponse.fromJson(user)).toList();
  }

  static Future<UserManagementResponse> getUser(String id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/admin/users/$id'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return UserManagementResponse.fromJson(data);
  }

  static Future<DriverResponse> createDriver(CreateDriverRequest request) async {
    final formData = FormData.fromMap({
      'email': request.email,
      'password': request.password,
      'firstName': request.firstName,
      'lastName': request.lastName,
      'phoneNumber': request.phoneNumber,
      'birthDate': request.birthDate.toIso8601String().split('T')[0],
      if (request.profilePicture != null)
        'profilePicture': await MultipartFile.fromFile(request.profilePicture!),
    });

    final response = await _dio.post(
      '$baseUrl/admin/drivers',
      data: formData,
      options: Options(
        headers: {
          'Authorization': 'Bearer ${AuthService.token}',
        },
      ),
    );

    if (response.statusCode == 201) {
      return DriverResponse.fromJson(response.data);
    } else {
      throw Exception('Failed to create driver');
    }
  }

  static Future<ChefResponse> createChef(CreateChefRequest request) async {
    final formData = FormData.fromMap({
      'email': request.email,
      'password': request.password,
      'firstName': request.firstName,
      'lastName': request.lastName,
      'phoneNumber': request.phoneNumber,
      'birthDate': request.birthDate.toIso8601String().split('T')[0],
      if (request.profilePicture != null)
        'profilePicture': await MultipartFile.fromFile(request.profilePicture!),
    });

    final response = await _dio.post(
      '$baseUrl/admin/chefs',
      data: formData,
      options: Options(
        headers: {
          'Authorization': 'Bearer ${AuthService.token}',
        },
      ),
    );

    if (response.statusCode == 201) {
      return ChefResponse.fromJson(response.data);
      } else {
      throw Exception('Failed to create chef');
    }
  }

  static Future<List<DriverResponse>> getAllDrivers() async {
    final response = await http.get(
      Uri.parse('$baseUrl/admin/drivers'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return (data as List).map((driver) => DriverResponse.fromJson(driver)).toList();
  }

  static Future<List<ChefResponse>> getAllChefs() async {
    final response = await http.get(
      Uri.parse('$baseUrl/admin/chefs'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return (data as List).map((chef) => ChefResponse.fromJson(chef)).toList();
  }

  static Future<bool> deleteDriver(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/admin/drivers/$id'),
      headers: _getHeaders(),
    );
    
    return response.statusCode == 200;
  }

  static Future<bool> assignRole(String userId, AssignRoleRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/admin/users/$userId/roles'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    return response.statusCode == 200;
  }

  static Future<bool> removeRole(String userId, String role) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/admin/users/$userId/roles/$role'),
      headers: _getHeaders(),
    );
    
    return response.statusCode == 200;
  }

  // ==================== CHAT ENDPOINTS ====================
  
  static Future<Map<String, dynamic>> sendMessage(SendMessageRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/chat/send'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    return _handleResponse(response);
  }

  static Future<List<ChatConversationResponse>> getConversations() async {
    final response = await http.get(
      Uri.parse('$baseUrl/chat/conversations'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return (data as List).map((conv) => ChatConversationResponse.fromJson(conv)).toList();
  }

  static Future<List<ChatMessageResponse>> getConversation(int orderId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/chat/conversation/$orderId'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return (data as List).map((msg) => ChatMessageResponse.fromJson(msg)).toList();
  }

  static Future<bool> markMessagesAsRead(MarkMessagesReadRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/chat/mark-read'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    return response.statusCode == 200;
  }

  static Future<UnreadCountResponse> getUnreadCount() async {
    final response = await http.get(
      Uri.parse('$baseUrl/chat/unread-count'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return UnreadCountResponse.fromJson(data);
  }

  // ==================== REVIEW ENDPOINTS ====================
  
  static Future<Map<String, dynamic>> createReview(CreateReviewRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/reviews'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    return _handleResponse(response);
  }

  static Future<List<ReviewResponse>> getOrderReviews(int orderId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/reviews/order/$orderId'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return (data as List).map((review) => ReviewResponse.fromJson(review)).toList();
  }

  static Future<List<ReviewResponse>> getMenuItemReviews(int menuItemId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/reviews/menu-item/$menuItemId'),
      headers: _getHeaders(includeAuth: false),
    );
    
    final data = _handleResponse(response);
    return (data as List).map((review) => ReviewResponse.fromJson(review)).toList();
  }

  static Future<List<ReviewResponse>> getDriverReviews(String driverId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/reviews/driver/$driverId'),
      headers: _getHeaders(includeAuth: false),
    );
    
    final data = _handleResponse(response);
    return (data as List).map((review) => ReviewResponse.fromJson(review)).toList();
  }

  static Future<ReviewSummaryResponse> getMenuItemReviewSummary(int menuItemId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/reviews/summary/menu-item/$menuItemId'),
      headers: _getHeaders(includeAuth: false),
    );
    
    final data = _handleResponse(response);
    return ReviewSummaryResponse.fromJson(data);
  }

  static Future<ReviewSummaryResponse> getDriverReviewSummary(String driverId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/reviews/summary/driver/$driverId'),
      headers: _getHeaders(includeAuth: false),
    );
    
    final data = _handleResponse(response);
    return ReviewSummaryResponse.fromJson(data);
  }

  static Future<bool> updateReview(int reviewId, UpdateReviewRequest request) async {
    final response = await http.put(
      Uri.parse('$baseUrl/reviews/$reviewId'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    return response.statusCode == 200;
  }

  static Future<bool> deleteReview(int reviewId) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/reviews/$reviewId'),
      headers: _getHeaders(),
    );
    
    return response.statusCode == 200;
  }

  // ==================== SAVED ORDERS ENDPOINTS ====================
  
  static Future<Map<String, dynamic>> saveOrder(SaveOrderRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/saved-orders/save'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    return _handleResponse(response);
  }

  static Future<List<SavedOrderResponse>> getMySavedOrders() async {
    final response = await http.get(
      Uri.parse('$baseUrl/saved-orders/my-saved-orders'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return (data as List).map((order) => SavedOrderResponse.fromJson(order)).toList();
  }

  static Future<Map<String, dynamic>> reorderFromSaved(ReorderFromSavedRequest request) async {
    final response = await http.post(
      Uri.parse('$baseUrl/saved-orders/reorder'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    return _handleResponse(response);
  }

  static Future<bool> updateSavedOrder(int id, UpdateSavedOrderRequest request) async {
    final response = await http.put(
      Uri.parse('$baseUrl/saved-orders/$id'),
      headers: _getHeaders(),
      body: json.encode(request.toJson()),
    );
    
    return response.statusCode == 200;
  }

  static Future<bool> deleteSavedOrder(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/saved-orders/$id'),
      headers: _getHeaders(),
    );
    
    return response.statusCode == 200;
  }

  static Future<List<SavedOrderResponse>> getRecentUsedOrders({int limit = 10}) async {
    final response = await http.get(
      Uri.parse('$baseUrl/saved-orders/recent?limit=$limit'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return (data as List).map((order) => SavedOrderResponse.fromJson(order)).toList();
  }

  // ==================== DELIVERY PHOTOS ENDPOINTS ====================
  
  static Future<DeliveryPhotoResponse> uploadDeliveryPhoto(
    File photoFile,
    UploadDeliveryPhotoRequest request,
  ) async {
    final formData = FormData.fromMap({
      'orderId': request.orderId,
      'description': request.description ?? '',
      'latitude': request.latitude,
      'longitude': request.longitude,
      'file': await MultipartFile.fromFile(photoFile.path),
    });

    final response = await _dio.post(
      '$baseUrl/delivery-photos/upload',
      data: formData,
      options: Options(
        headers: {
          'Authorization': 'Bearer ${AuthService.token}',
        },
      ),
    );

    if (response.statusCode == 200) {
      return DeliveryPhotoResponse.fromJson(response.data);
    } else {
      throw Exception('Failed to upload delivery photo');
    }
  }

  static Future<List<DeliveryPhotoResponse>> getOrderDeliveryPhotos(int orderId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/delivery-photos/order/$orderId'),
      headers: _getHeaders(),
    );
    
    final data = _handleResponse(response);
    return (data as List).map((photo) => DeliveryPhotoResponse.fromJson(photo)).toList();
  }

  static Future<bool> deleteDeliveryPhoto(int photoId) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/delivery-photos/$photoId'),
      headers: _getHeaders(),
    );
    
    return response.statusCode == 200;
  }
}