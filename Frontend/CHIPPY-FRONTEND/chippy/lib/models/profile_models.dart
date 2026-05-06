class ProfileResponse {
  final String email;
  final String phoneNumber;
  final String firstName;
  final String lastName;
  final String? middleName;
  final String? birthDate;
  final String? profileImagePath;
  final String? photoUrl;
  final String? address;
  final String? city;
  final String? postalCode;
  final bool isPhoneVerified;

  ProfileResponse({
    required this.email,
    required this.phoneNumber,
    required this.firstName,
    required this.lastName,
    this.middleName,
    this.birthDate,
    this.profileImagePath,
    this.photoUrl,
    this.address,
    this.city,
    this.postalCode,
    this.isPhoneVerified = false,
  });

  factory ProfileResponse.fromJson(Map<String, dynamic> json) {
    return ProfileResponse(
      email: json['email'] ?? '',
      phoneNumber: json['phoneNumber'] ?? '',
      firstName: json['firstName'] ?? '',
      lastName: json['lastName'] ?? '',
      middleName: json['middleName'],
      birthDate: json['birthDate'],
      profileImagePath: json['profileImagePath'],
      photoUrl: json['photoUrl'],
      address: json['address'],
      city: json['city'],
      postalCode: json['postalCode'],
      isPhoneVerified: json['isPhoneVerified'] ?? false,
    );
  }

  String get fullName => '$firstName $lastName';
}

class ProfileUpdateRequest {
  final String firstName;
  final String lastName;
  final String? middleName;
  final String phoneNumber;
  final String? email;
  final String? birthDate;
  final String? address;
  final String? city;
  final String? postalCode;

  ProfileUpdateRequest({
    required this.firstName,
    required this.lastName,
    this.middleName,
    required this.phoneNumber,
    this.email,
    this.birthDate,
    this.address,
    this.city,
    this.postalCode,
  });

  Map<String, dynamic> toJson() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'middleName': middleName,
      'phoneNumber': phoneNumber,
      'email': email,
      'birthDate': birthDate,
      'address': address,
      'city': city,
      'postalCode': postalCode,
    };
  }
}
