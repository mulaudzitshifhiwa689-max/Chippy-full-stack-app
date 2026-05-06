class AddressValidationRequest {
  final String address;

  AddressValidationRequest({
    required this.address,
  });

  Map<String, dynamic> toJson() {
    return {
      'address': address,
    };
  }
}

class AddressValidationResponse {
  final bool isValid;
  final String formattedAddress;
  final double latitude;
  final double longitude;
  final String? errorMessage;
  final List<AddressSuggestion>? suggestions;

  AddressValidationResponse({
    required this.isValid,
    required this.formattedAddress,
    required this.latitude,
    required this.longitude,
    this.errorMessage,
    this.suggestions,
  });

  factory AddressValidationResponse.fromJson(Map<String, dynamic> json) {
    return AddressValidationResponse(
      isValid: json['isValid'] ?? false,
      formattedAddress: json['formattedAddress'] ?? '',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      errorMessage: json['errorMessage'],
      suggestions: json['suggestions'] != null
          ? (json['suggestions'] as List)
              .map((suggestion) => AddressSuggestion.fromJson(suggestion))
              .toList()
          : null,
    );
  }
}

class AddressSuggestionRequest {
  final String query;

  AddressSuggestionRequest({
    required this.query,
  });

  Map<String, dynamic> toJson() {
    return {
      'query': query,
    };
  }
}

class AddressSuggestionResponse {
  final List<AddressSuggestion> suggestions;
  final bool hasExactMatch;
  final String? message;

  AddressSuggestionResponse({
    required this.suggestions,
    required this.hasExactMatch,
    this.message,
  });

  factory AddressSuggestionResponse.fromJson(Map<String, dynamic> json) {
    return AddressSuggestionResponse(
      suggestions: (json['suggestions'] as List)
          .map((suggestion) => AddressSuggestion.fromJson(suggestion))
          .toList(),
      hasExactMatch: json['hasExactMatch'] ?? false,
      message: json['message'],
    );
  }
}

class AddressSuggestion {
  final String formattedAddress;
  final double latitude;
  final double longitude;
  final String placeType;
  final String relevance;
  final String? streetNumber;
  final String? streetName;
  final String? suburb;
  final String? city;
  final String? province;
  final String? postalCode;
  final String? country;

  AddressSuggestion({
    required this.formattedAddress,
    required this.latitude,
    required this.longitude,
    required this.placeType,
    required this.relevance,
    this.streetNumber,
    this.streetName,
    this.suburb,
    this.city,
    this.province,
    this.postalCode,
    this.country,
  });

  factory AddressSuggestion.fromJson(Map<String, dynamic> json) {
    return AddressSuggestion(
      formattedAddress: json['formattedAddress'] ?? '',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      placeType: json['placeType'] ?? 'address',
      relevance: json['relevance'] ?? 'medium',
      streetNumber: json['streetNumber'],
      streetName: json['streetName'],
      suburb: json['suburb'],
      city: json['city'],
      province: json['province'],
      postalCode: json['postalCode'],
      country: json['country'],
    );
  }
}
