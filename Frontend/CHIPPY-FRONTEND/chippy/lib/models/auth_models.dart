import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class LoginRequest {
  final String email;
  final String password;

  LoginRequest({
    required this.email,
    required this.password,
  });

  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'password': password,
    };
  }
}

class LoginResponse {
  final String token;

  LoginResponse({
    required this.token,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      token: json['token'],
    );
  }
}

class RegisterRequest {
  final String phoneNumber;
  final String email;
  final String firstName;
  final String lastName;
  final DateTime birthDate;
  final String password;
  final String confirmPassword;
  final String role;

  RegisterRequest({
    required this.phoneNumber,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.birthDate,
    required this.password,
    required this.confirmPassword,
    required this.role,
  });

  Map<String, dynamic> toJson() {
    return {
      'phoneNumber': phoneNumber,
      'email': email,
      'firstName': firstName,
      'lastName': lastName,
      'birthDate': birthDate.toIso8601String().split('T')[0], // Format as YYYY-MM-DD
      'password': password,
      'confirmPassword': confirmPassword,
      'role': role,
    };
  }
}

class SendVerificationCodeRequest {
  final String phoneNumber;

  SendVerificationCodeRequest({
    required this.phoneNumber,
  });

  Map<String, dynamic> toJson() {
    return {
      'phoneNumber': phoneNumber,
    };
  }
}

class VerifyPhoneRequest {
  final String phoneNumber;
  final String verificationCode;

  VerifyPhoneRequest({
    required this.phoneNumber,
    required this.verificationCode,
  });

  Map<String, dynamic> toJson() {
    return {
      'phoneNumber': phoneNumber,
      'verificationCode': verificationCode,
    };
  }
}

class VerificationResponse {
  final bool success;
  final String message;
  final bool isPhoneVerified;

  VerificationResponse({
    required this.success,
    required this.message,
    required this.isPhoneVerified,
  });

  factory VerificationResponse.fromJson(Map<String, dynamic> json) {
    return VerificationResponse(
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      isPhoneVerified: json['isPhoneVerified'] ?? false,
    );
  }
}

class User {
  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final String? phoneNumber;
  final bool isPhoneVerified;
  final String? profileImagePath;
  final DateTime? birthDate;
  final List<String> roles;

  User({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.phoneNumber,
    required this.isPhoneVerified,
    this.profileImagePath,
    this.birthDate,
    this.roles = const [],
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? '',
      email: json['email'] ?? '',
      firstName: json['firstName'] ?? '',
      lastName: json['lastName'] ?? '',
      phoneNumber: json['phoneNumber'],
      isPhoneVerified: json['isPhoneVerified'] ?? false,
      profileImagePath: json['profileImagePath'],
      birthDate: json['birthDate'] != null 
          ? DateTime.tryParse(json['birthDate']) 
          : null,
      roles: (json['roles'] as List?)?.cast<String>() ?? [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'firstName': firstName,
      'lastName': lastName,
      'phoneNumber': phoneNumber,
      'isPhoneVerified': isPhoneVerified,
      'profileImagePath': profileImagePath,
      'birthDate': birthDate?.toIso8601String(),
      'roles': roles,
    };
  }

  String get fullName => '$firstName $lastName';
  bool get isCustomer => roles.contains('Customer');
  bool get isDriver => roles.contains('DeliveryDriver');
  bool get isChef => roles.contains('Chef');
  bool get isAdmin => roles.contains('Admin');
}

class RoleType {
  static const String customer = 'Customer';
  static const String deliveryDriver = 'DeliveryDriver';
  static const String chef = 'Chef';
  static const String admin = 'Admin';
}

class AuthService {
  static String? _token;
  static User? _currentUser;

  static String? get token => _token;
  static User? get currentUser => _currentUser;
  static bool get isAuthenticated => _token != null && _currentUser != null;

  static void setToken(String token) {
    _token = token;
  }

  static void setCurrentUser(User user) {
    _currentUser = user;
  }

  static void clearAuth() {
    print('AuthService: clearAuth() called - clearing token and user');
    print('AuthService: Stack trace: ${StackTrace.current}');
    _token = null;
    _currentUser = null;
  }

  static Map<String, String> getAuthHeaders() {
    if (_token != null) {
      return {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_token',
      };
    }
    return {
      'Content-Type': 'application/json',
    };
  }

  static Future<void> loadAuthFromStorage() async {
    try {
      print('AuthService: Loading auth from storage...');
      final prefs = await SharedPreferences.getInstance();
      final storedToken = prefs.getString('auth_token');
      final storedUserData = prefs.getString('user_data');

      if (storedToken != null && storedUserData != null) {
        _token = storedToken;
        _currentUser = User.fromJson(jsonDecode(storedUserData));
        print('AuthService: Auth loaded successfully - User: ${_currentUser?.email}, Token exists: ${_token != null}');
      } else {
        print('AuthService: No stored auth found (token: ${storedToken != null}, user: ${storedUserData != null})');
      }
    } catch (e) {
      print('AuthService: Error loading auth from storage: $e');
    }
  }

  static Future<void> saveAuthToStorage(String token, User user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', token);
      await prefs.setString('user_data', jsonEncode(user.toJson()));
      print('Auth saved to storage: ${user.email}');
    } catch (e) {
      print('Error saving auth to storage: $e');
    }
  }
}
