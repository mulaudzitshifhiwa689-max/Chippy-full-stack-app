import 'profile_models.dart';

class CreateDriverRequest {
  final String email;
  final String password;
  final String firstName;
  final String lastName;
  final String phoneNumber;
  final DateTime birthDate;
  final String? profilePicture; // File path

  CreateDriverRequest({
    required this.email,
    required this.password,
    required this.firstName,
    required this.lastName,
    required this.phoneNumber,
    required this.birthDate,
    this.profilePicture,
  });

  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'password': password,
      'firstName': firstName,
      'lastName': lastName,
      'phoneNumber': phoneNumber,
      'birthDate': birthDate.toIso8601String().split('T')[0],
    };
  }
}

class DriverResponse extends ProfileResponse {
  final String id;
  final DateTime createdAt;

  DriverResponse({
    required this.id,
    required super.email,
    required super.phoneNumber,
    required super.firstName,
    required super.lastName,
    super.birthDate,
    super.profileImagePath,
    super.isPhoneVerified = false,
    required this.createdAt,
  });

  factory DriverResponse.fromJson(Map<String, dynamic> json) {
    return DriverResponse(
      id: json['id'],
      email: json['email'] ?? '',
      phoneNumber: json['phoneNumber'] ?? '',
      firstName: json['firstName'] ?? '',
      lastName: json['lastName'] ?? '',
      birthDate: json['birthDate'],
      profileImagePath: json['profileImagePath'],
      isPhoneVerified: json['isPhoneVerified'] ?? false,
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

class CreateChefRequest {
  final String email;
  final String password;
  final String firstName;
  final String lastName;
  final String phoneNumber;
  final DateTime birthDate;
  final String? profilePicture; // File path

  CreateChefRequest({
    required this.email,
    required this.password,
    required this.firstName,
    required this.lastName,
    required this.phoneNumber,
    required this.birthDate,
    this.profilePicture,
  });

  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'password': password,
      'firstName': firstName,
      'lastName': lastName,
      'phoneNumber': phoneNumber,
      'birthDate': birthDate.toIso8601String().split('T')[0],
    };
  }
}

class ChefResponse extends ProfileResponse {
  final String id;
  final DateTime createdAt;

  ChefResponse({
    required this.id,
    required super.email,
    required super.phoneNumber,
    required super.firstName,
    required super.lastName,
    super.birthDate,
    super.profileImagePath,
    super.isPhoneVerified = false,
    required this.createdAt,
  });

  factory ChefResponse.fromJson(Map<String, dynamic> json) {
    return ChefResponse(
      id: json['id'],
      email: json['email'] ?? '',
      phoneNumber: json['phoneNumber'] ?? '',
      firstName: json['firstName'] ?? '',
      lastName: json['lastName'] ?? '',
      birthDate: json['birthDate'],
      profileImagePath: json['profileImagePath'],
      isPhoneVerified: json['isPhoneVerified'] ?? false,
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

class UserManagementResponse {
  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final String? phoneNumber;
  final bool isPhoneVerified;
  final DateTime? birthDate;
  final String? profileImagePath;
  final List<String>? roles;

  UserManagementResponse({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.phoneNumber,
    required this.isPhoneVerified,
    this.birthDate,
    this.profileImagePath,
    this.roles,
  });

  factory UserManagementResponse.fromJson(Map<String, dynamic> json) {
    return UserManagementResponse(
      id: json['id'],
      email: json['email'] ?? '',
      firstName: json['firstName'] ?? '',
      lastName: json['lastName'] ?? '',
      phoneNumber: json['phoneNumber'],
      isPhoneVerified: json['isPhoneVerified'] ?? false,
      birthDate: json['birthDate'] != null 
          ? DateTime.tryParse(json['birthDate']) 
          : null,
      profileImagePath: json['profileImagePath'],
      roles: (json['roles'] as List?)?.cast<String>(),
    );
  }

  String get fullName => '$firstName $lastName';
}

class AssignRoleRequest {
  final String role;

  AssignRoleRequest({
    required this.role,
  });

  Map<String, dynamic> toJson() {
    return {
      'role': role,
    };
  }
}

class AnalyticsResponse {
  final int totalOrders;
  final double totalRevenue;
  final int totalCustomers;
  final int totalDrivers;
  final int totalChefs;
  final List<OrderAnalytics> ordersByStatus;
  final List<RevenueAnalytics> revenueByDay;

  AnalyticsResponse({
    required this.totalOrders,
    required this.totalRevenue,
    required this.totalCustomers,
    required this.totalDrivers,
    required this.totalChefs,
    required this.ordersByStatus,
    required this.revenueByDay,
  });

  factory AnalyticsResponse.fromJson(Map<String, dynamic> json) {
    return AnalyticsResponse(
      totalOrders: json['totalOrders'],
      totalRevenue: (json['totalRevenue'] as num).toDouble(),
      totalCustomers: json['totalCustomers'],
      totalDrivers: json['totalDrivers'],
      totalChefs: json['totalChefs'],
      ordersByStatus: (json['ordersByStatus'] as List)
          .map((analytics) => OrderAnalytics.fromJson(analytics))
          .toList(),
      revenueByDay: (json['revenueByDay'] as List)
          .map((analytics) => RevenueAnalytics.fromJson(analytics))
          .toList(),
    );
  }
}

class OrderAnalytics {
  final String status;
  final int count;

  OrderAnalytics({
    required this.status,
    required this.count,
  });

  factory OrderAnalytics.fromJson(Map<String, dynamic> json) {
    return OrderAnalytics(
      status: json['status'],
      count: json['count'],
    );
  }
}

class RevenueAnalytics {
  final String date;
  final double revenue;

  RevenueAnalytics({
    required this.date,
    required this.revenue,
  });

  factory RevenueAnalytics.fromJson(Map<String, dynamic> json) {
    return RevenueAnalytics(
      date: json['date'],
      revenue: (json['revenue'] as num).toDouble(),
    );
  }
}
