import 'emergency_contact.dart';

class UserModel {
  final String uid;
  final String name;
  final DateTime dob;
  final String gender;
  final String address;
  final String phone;
  final String email;
  final String? govIdUrl;
  final String? bloodType;
  final String? allergies;
  final String? medicalConditions;
  final List<EmergencyContact> emergencyContacts;
  final bool motionEnabled;
  final double shakeSensitivity;
  final String? pin;
  final String mode; // 'safety' or 'helper'
  final bool approved;
  final String country;
  final String? fcmToken;
  final bool helperAvailable;
  final double helperRadius;
  final double? lastLat;
  final double? lastLng;

  UserModel({
    required this.uid,
    required this.name,
    required this.dob,
    required this.gender,
    required this.address,
    required this.phone,
    required this.email,
    this.govIdUrl,
    this.bloodType,
    this.allergies,
    this.medicalConditions,
    this.emergencyContacts = const [],
    this.motionEnabled = false,
    this.shakeSensitivity = 0.5,
    this.pin,
    this.mode = 'safety',
    this.approved = false,
    this.country = 'IN',
    this.fcmToken,
    this.helperAvailable = false,
    this.helperRadius = 5.0,
    this.lastLat,
    this.lastLng,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'dob': dob.toIso8601String(),
      'gender': gender,
      'address': address,
      'phone': phone,
      'email': email,
      'gov_id_url': govIdUrl,
      'blood_type': bloodType,
      'allergies': allergies,
      'medical_conditions': medicalConditions,
      'emergency_contacts': emergencyContacts.map((e) => e.toMap()).toList(),
      'motion_enabled': motionEnabled,
      'shake_sensitivity': shakeSensitivity,
      'pin': pin,
      'mode': mode,
      'approved': approved,
      'country': country,
      'fcm_token': fcmToken,
      'helper_available': helperAvailable,
      'helper_radius': helperRadius,
      'last_lat': lastLat,
      'last_lng': lastLng,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      dob: DateTime.tryParse(map['dob'] ?? '') ?? DateTime(2000),
      gender: map['gender'] ?? '',
      address: map['address'] ?? '',
      phone: map['phone'] ?? '',
      email: map['email'] ?? '',
      govIdUrl: map['gov_id_url'],
      bloodType: map['blood_type'],
      allergies: map['allergies'],
      medicalConditions: map['medical_conditions'],
      emergencyContacts:
          (map['emergency_contacts'] as List<dynamic>?)
              ?.map(
                (e) => EmergencyContact.fromMap(
                  e is Map<String, dynamic> ? e : Map<String, dynamic>.from(e),
                ),
              )
              .toList() ??
          [],
      motionEnabled: map['motion_enabled'] ?? false,
      shakeSensitivity: (map['shake_sensitivity'] ?? 0.5).toDouble(),
      pin: map['pin'],
      mode: map['mode'] ?? 'safety',
      approved: map['approved'] ?? false,
      country: map['country'] ?? 'IN',
      fcmToken: map['fcm_token'],
      helperAvailable: map['helper_available'] ?? false,
      helperRadius: (map['helper_radius'] ?? 5.0).toDouble(),
      lastLat: (map['last_lat'] as num?)?.toDouble(),
      lastLng: (map['last_lng'] as num?)?.toDouble(),
    );
  }

  UserModel copyWith({
    String? uid,
    String? name,
    DateTime? dob,
    String? gender,
    String? address,
    String? phone,
    String? email,
    String? govIdUrl,
    String? bloodType,
    String? allergies,
    String? medicalConditions,
    List<EmergencyContact>? emergencyContacts,
    bool? motionEnabled,
    double? shakeSensitivity,
    String? pin,
    String? mode,
    bool? approved,
    String? country,
    String? fcmToken,
    bool? helperAvailable,
    double? helperRadius,
    double? lastLat,
    double? lastLng,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      dob: dob ?? this.dob,
      gender: gender ?? this.gender,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      govIdUrl: govIdUrl ?? this.govIdUrl,
      bloodType: bloodType ?? this.bloodType,
      allergies: allergies ?? this.allergies,
      medicalConditions: medicalConditions ?? this.medicalConditions,
      emergencyContacts: emergencyContacts ?? this.emergencyContacts,
      motionEnabled: motionEnabled ?? this.motionEnabled,
      shakeSensitivity: shakeSensitivity ?? this.shakeSensitivity,
      pin: pin ?? this.pin,
      mode: mode ?? this.mode,
      approved: approved ?? this.approved,
      country: country ?? this.country,
      fcmToken: fcmToken ?? this.fcmToken,
      helperAvailable: helperAvailable ?? this.helperAvailable,
      helperRadius: helperRadius ?? this.helperRadius,
      lastLat: lastLat ?? this.lastLat,
      lastLng: lastLng ?? this.lastLng,
    );
  }
}
