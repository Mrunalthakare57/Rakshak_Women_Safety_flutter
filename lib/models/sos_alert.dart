enum AlertStatus { active, responded, expired }

enum TriggerType {
  button,
  shake,
  drop,
  volume,
  power,
  timer,
  wearable,
  fakeCall,
}

class SosAlert {
  final String id;
  final String userId;
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final AlertStatus status;
  final String? responderId;
  final List<String> recordingUrls;
  final TriggerType triggerType;
  final String? userName; // anonymized
  final String? bloodType;
  final String? medicalConditions;
  final String? allergies;
  final String country;

  SosAlert({
    required this.id,
    required this.userId,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    this.status = AlertStatus.active,
    this.responderId,
    this.recordingUrls = const [],
    this.triggerType = TriggerType.button,
    this.userName,
    this.bloodType,
    this.medicalConditions,
    this.allergies,
    this.country = 'IN',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'latitude': latitude,
      'longitude': longitude,
      'timestamp': timestamp.toIso8601String(),
      'status': status.name,
      'responder_id': responderId,
      'recording_urls': recordingUrls,
      'trigger_type': triggerType.name,
      'user_name': userName,
      'blood_type': bloodType,
      'medical_conditions': medicalConditions,
      'allergies': allergies,
      'country': country,
    };
  }

  factory SosAlert.fromMap(Map<String, dynamic> map) {
    return SosAlert(
      id: map['id'] ?? '',
      userId: map['user_id'] ?? '',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      timestamp: DateTime.tryParse(map['timestamp'] ?? '') ?? DateTime.now(),
      status: AlertStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => AlertStatus.active,
      ),
      responderId: map['responder_id'],
      recordingUrls: List<String>.from(map['recording_urls'] ?? []),
      triggerType: TriggerType.values.firstWhere(
        (e) => e.name == map['trigger_type'],
        orElse: () => TriggerType.button,
      ),
      userName: map['user_name'],
      bloodType: map['blood_type'],
      medicalConditions: map['medical_conditions'],
      allergies: map['allergies'],
      country: map['country'] ?? 'IN',
    );
  }

  SosAlert copyWith({
    String? id,
    String? userId,
    double? latitude,
    double? longitude,
    DateTime? timestamp,
    AlertStatus? status,
    String? responderId,
    List<String>? recordingUrls,
    TriggerType? triggerType,
    String? userName,
    String? bloodType,
    String? medicalConditions,
    String? allergies,
    String? country,
  }) {
    return SosAlert(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
      responderId: responderId ?? this.responderId,
      recordingUrls: recordingUrls ?? this.recordingUrls,
      triggerType: triggerType ?? this.triggerType,
      userName: userName ?? this.userName,
      bloodType: bloodType ?? this.bloodType,
      medicalConditions: medicalConditions ?? this.medicalConditions,
      allergies: allergies ?? this.allergies,
      country: country ?? this.country,
    );
  }
}
