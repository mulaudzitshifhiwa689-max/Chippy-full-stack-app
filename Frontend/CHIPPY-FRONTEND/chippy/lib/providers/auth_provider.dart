import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/auth_models.dart';
import '../services/api_service.dart';

enum AuthStatus {
  initial,
  authenticated,
  unauthenticated,
  loading,
  error,
}

class AuthProvider with ChangeNotifier {
  AuthStatus _status = AuthStatus.initial;
  User? _user;
  String? _errorMessage;

  AuthStatus get status => _status;
  User? get user => _user;
  String? get errorMessage => _errorMessage;

  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isLoading => _status == AuthStatus.loading;
  String? get token => AuthService.token;
  
  String? getToken() => AuthService.token;

  AuthProvider() {
    _loadAuthState();
  }

  Future<void> _loadAuthState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      final userData = prefs.getString('user_data');

      if (token != null && userData != null) {
        AuthService.setToken(token);
        _user = User.fromJson(jsonDecode(userData));
        AuthService.setCurrentUser(_user!);
        _status = AuthStatus.authenticated;
        notifyListeners();
      } else {
        _status = AuthStatus.unauthenticated;
        notifyListeners();
      }
    } catch (e) {
      _status = AuthStatus.unauthenticated;
      notifyListeners();
    }
  }

  Future<void> login(String email, String password) async {
    try {
      _updateStatus(AuthStatus.loading);
      
      final request = LoginRequest(
        email: email,
        password: password,
      );
      
      final response = await ApiService.login(request);
      
      // Store token
      AuthService.setToken(response.token);
      
      // Decode JWT token to get user info
      // In a real app, you'd use a JWT library to decode the token
      // For now, we'll call the profile endpoint to get user data
      final profile = await ApiService.getProfile();
      
      _user = User(
        id: '', // You'd get this from JWT claims
        email: profile.email,
        firstName: profile.firstName,
        lastName: profile.lastName,
        phoneNumber: profile.phoneNumber,
        isPhoneVerified: profile.isPhoneVerified,
        profileImagePath: profile.profileImagePath,
        birthDate: profile.birthDate != null ? DateTime.tryParse(profile.birthDate!) : null,
        roles: [], // You'd get this from JWT claims
      );
      
      AuthService.setCurrentUser(_user!);
      
      // Save auth data to persistent storage
      await AuthService.saveAuthToStorage(response.token, _user!);
      
      _updateStatus(AuthStatus.authenticated);
      
      print('AuthProvider: Login successful, user authenticated');
      notifyListeners();
      
    } catch (e) {
      _handleError('Login failed: ${e.toString()}');
    }
  }

  Future<void> register({
    required String email,
    required String password,
    required String confirmPassword,
    required String firstName,
    required String lastName,
    required String phoneNumber,
    required DateTime birthDate,
  }) async {
    try {
      _updateStatus(AuthStatus.loading);
      
      final request = RegisterRequest(
        email: email,
        password: password,
        confirmPassword: confirmPassword,
        firstName: firstName,
        lastName: lastName,
        phoneNumber: phoneNumber,
        birthDate: birthDate,
        role: RoleType.customer,
      );
      
      await ApiService.register(request);
      
      // After successful registration, login automatically
      await login(email, password);
      
    } catch (e) {
      _handleError('Registration failed: ${e.toString()}');
    }
  }

  Future<bool> sendVerificationCode(String phoneNumber) async {
    try {
      final request = SendVerificationCodeRequest(phoneNumber: phoneNumber);
      await ApiService.sendVerificationCode(request);
      return true;
    } catch (e) {
      _handleError('Failed to send verification code: ${e.toString()}');
      return false;
    }
  }

  Future<bool> verifyPhone(String phoneNumber, String verificationCode) async {
    try {
      final request = VerifyPhoneRequest(
        phoneNumber: phoneNumber,
        verificationCode: verificationCode,
      );
      
      final response = await ApiService.verifyPhone(request);
      
      if (response.success && _user != null) {
        _user = User(
          id: _user!.id,
          email: _user!.email,
          firstName: _user!.firstName,
          lastName: _user!.lastName,
          phoneNumber: _user!.phoneNumber,
          isPhoneVerified: response.isPhoneVerified,
          profileImagePath: _user!.profileImagePath,
          birthDate: _user!.birthDate,
          roles: _user!.roles,
        );
        
        AuthService.setCurrentUser(_user!);
        notifyListeners();
        
        // Persist updated user data
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_data', jsonEncode({
          'email': _user!.email,
          'firstName': _user!.firstName,
          'lastName': _user!.lastName,
          'phoneNumber': _user!.phoneNumber,
          'isPhoneVerified': _user!.isPhoneVerified,
          'profileImagePath': _user!.profileImagePath,
          'birthDate': _user!.birthDate?.toIso8601String(),
          'roles': _user!.roles,
        }));
      }
      
      return response.success;
    } catch (e) {
      _handleError('Phone verification failed: ${e.toString()}');
      return false;
    }
  }

  Future<void> logout() async {
    try {
      // Clear local storage
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_token');
      await prefs.remove('user_data');
      
      // Clear service state
      AuthService.clearAuth();
      
      // Clear provider state
      _user = null;
      _errorMessage = null;
      _updateStatus(AuthStatus.unauthenticated);
      
    } catch (e) {
      _handleError('Logout failed: ${e.toString()}');
    }
  }

  Future<void> refreshUserData() async {
    try {
      if (!isAuthenticated) return;
      
      final profile = await ApiService.getProfile();
      
      if (_user != null) {
        _user = User(
          id: _user!.id,
          email: profile.email,
          firstName: profile.firstName,
          lastName: profile.lastName,
          phoneNumber: profile.phoneNumber,
          isPhoneVerified: profile.isPhoneVerified,
          profileImagePath: profile.profileImagePath,
          birthDate: profile.birthDate != null ? DateTime.tryParse(profile.birthDate!) : null,
          roles: _user!.roles, // Keep existing roles, or fetch from JWT
        );
        
        AuthService.setCurrentUser(_user!);
        notifyListeners();
        
        // Persist updated user data
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_data', jsonEncode({
          'email': _user!.email,
          'firstName': _user!.firstName,
          'lastName': _user!.lastName,
          'phoneNumber': _user!.phoneNumber,
          'isPhoneVerified': _user!.isPhoneVerified,
          'profileImagePath': _user!.profileImagePath,
          'birthDate': _user!.birthDate?.toIso8601String(),
          'roles': _user!.roles,
        }));
      }
      
    } catch (e) {
      _handleError('Failed to refresh user data: ${e.toString()}');
    }
  }

  void _updateStatus(AuthStatus status) {
    _status = status;
    _errorMessage = null;
    notifyListeners();
  }

  void _handleError(String error) {
    _errorMessage = error;
    _status = AuthStatus.error;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    if (_status == AuthStatus.error) {
      _status = isAuthenticated ? AuthStatus.authenticated : AuthStatus.unauthenticated;
    }
    notifyListeners();
  }
}
