class CountryConfig {
  final String countryCode;
  final String name;
  final String emergencyNumber;
  final String? policeNumber;
  final String? ambulanceNumber;
  final String? womenHelpline;

  // Keep for local fallback
  final List<String> idTypes;
  final String phonePrefix;

  CountryConfig({
    required this.countryCode,
    required this.name,
    required this.emergencyNumber,
    this.policeNumber,
    this.ambulanceNumber,
    this.womenHelpline,
    this.idTypes = const [],
    this.phonePrefix = '+91',
  });

  Map<String, dynamic> toMap() {
    return {
      'country_code': countryCode,
      'country_name': name,
      'emergency_number': emergencyNumber,
      'police_number': policeNumber,
      'ambulance_number': ambulanceNumber,
      'women_helpline': womenHelpline,
    };
  }

  factory CountryConfig.fromMap(Map<String, dynamic> map) {
    return CountryConfig(
      countryCode: map['country_code'] ?? map['countryCode'] ?? '',
      name: map['country_name'] ?? map['name'] ?? '',
      emergencyNumber:
          map['emergency_number'] ?? map['emergencyNumber'] ?? '112',
      policeNumber: map['police_number'],
      ambulanceNumber: map['ambulance_number'],
      womenHelpline: map['women_helpline'],
      idTypes: List<String>.from(map['idTypes'] ?? []),
      phonePrefix: map['phonePrefix'] ?? '+91',
    );
  }

  /// Built-in defaults for common countries
  static final Map<String, CountryConfig> defaults = {
    'IN': CountryConfig(
      countryCode: 'IN',
      name: 'India',
      emergencyNumber: '112',
      policeNumber: '100',
      ambulanceNumber: '108',
      womenHelpline: '1091',
      idTypes: ['Aadhaar Card', 'PAN Card', 'Voter ID', 'Passport'],
      phonePrefix: '+91',
    ),
    'US': CountryConfig(
      countryCode: 'US',
      name: 'United States',
      emergencyNumber: '911',
      policeNumber: '911',
      ambulanceNumber: '911',
      idTypes: ['Driver\'s License', 'State ID', 'Passport', 'SSN Card'],
      phonePrefix: '+1',
    ),
    'GB': CountryConfig(
      countryCode: 'GB',
      name: 'United Kingdom',
      emergencyNumber: '999',
      policeNumber: '999',
      ambulanceNumber: '999',
      idTypes: ['Driving Licence', 'Passport', 'National ID'],
      phonePrefix: '+44',
    ),
  };
}
