import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../models/sos_alert.dart';
import '../models/user_model.dart';
import 'database_service.dart';
import 'location_service.dart';
import 'sms_service.dart';
import 'recording_service.dart';
import 'notification_service.dart';

/// Orchestrates the entire SOS flow:
/// trigger → countdown → send alert → SMS → start recording
class SosService extends ChangeNotifier {
  final DatabaseService _databaseService;
  final LocationService _locationService;
  final SmsService _smsService;
  final RecordingService _recordingService;

  SosAlert? _activeAlert;
  bool _isSending = false;
  bool _isCountingDown = false;
  int _countdownSeconds = 5;
  String? _lastError;

  SosAlert? get activeAlert => _activeAlert;
  bool get isSending => _isSending;
  bool get isCountingDown => _isCountingDown;
  int get countdownSeconds => _countdownSeconds;
  String? get lastError => _lastError;

  SosService({
    required DatabaseService databaseService,
    required LocationService locationService,
    required SmsService smsService,
    required RecordingService recordingService,
    required NotificationService notificationService,
  }) : _databaseService = databaseService,
       _locationService = locationService,
       _smsService = smsService,
       _recordingService = recordingService;

  void cancelCountdown() {
    _isCountingDown = false;
    _countdownSeconds = 0;
    notifyListeners();
  }

  /// Main SOS method — sends alert, SMS, starts recording.
  /// Each step is independent; one step failing won't block others.
  Future<SosAlert?> sendSos({
    required UserModel user,
    required TriggerType trigger,
  }) async {
    if (_isSending) return null;
    _isSending = true;
    _lastError = null;
    notifyListeners();

    try {
      // 1. Get current location (with fallback)
      debugPrint('[SOS] Step 1: Getting location...');
      double lat = 0;
      double lng = 0;

      try {
        final position = await _locationService.getCurrentLocation();
        if (position != null) {
          lat = position.latitude;
          lng = position.longitude;
          debugPrint('[SOS] Location: $lat, $lng');
        } else {
          debugPrint('[SOS] ⚠️ Location unavailable — using cached or 0,0');
          lat = _locationService.latitude ?? 0;
          lng = _locationService.longitude ?? 0;
        }
      } catch (e) {
        debugPrint('[SOS] Location error: $e — using cached');
        lat = _locationService.latitude ?? 0;
        lng = _locationService.longitude ?? 0;
      }

      // 2. Create alert object
      final alertId = const Uuid().v4();
      final alert = SosAlert(
        id: alertId,
        userId: user.uid,
        latitude: lat,
        longitude: lng,
        timestamp: DateTime.now(),
        triggerType: trigger,
        userName: _anonymizeName(user.name),
        bloodType: user.bloodType,
        medicalConditions: user.medicalConditions,
        allergies: user.allergies,
        country: user.country,
      );

      // Set active immediately so UI updates
      _activeAlert = alert;
      notifyListeners();

      // 3. Save to database (non-blocking — don't let DB failure stop SMS)
      debugPrint('[SOS] Step 2: Saving to database...');
      try {
        final connectivity = await Connectivity().checkConnectivity();
        final isOnline = !connectivity.contains(ConnectivityResult.none);
        if (isOnline) {
          await _databaseService.createAlert(alert);
          debugPrint('[SOS] Alert saved to database ✅');
        } else {
          debugPrint('[SOS] ⚠️ Offline — skipping database');
        }
      } catch (e) {
        debugPrint('[SOS] DB error (continuing): $e');
      }

      // 4. Send SMS to emergency contacts (background — most important step!)
      debugPrint(
        '[SOS] Step 3: Sending SMS to ${user.emergencyContacts.length} contacts...',
      );
      String? firstContactPhone;
      try {
        final contactPhones = user.emergencyContacts
            .map((c) => c.phone)
            .toList();
        if (contactPhones.isNotEmpty) {
          firstContactPhone = contactPhones.first;
          await _smsService.sendToContacts(
            phones: contactPhones,
            lat: lat,
            lng: lng,
            name: user.name,
          );
          debugPrint('[SOS] SMS sent ✅');
        } else {
          debugPrint('[SOS] ⚠️ No emergency contacts configured!');
        }
      } catch (e) {
        debugPrint('[SOS] SMS error (continuing): $e');
      }

      // 5. Call first emergency contact
      if (firstContactPhone != null) {
        debugPrint('[SOS] Step 4: Calling $firstContactPhone...');
        try {
          final callUri = Uri.parse('tel:$firstContactPhone');
          if (await canLaunchUrl(callUri)) {
            await launchUrl(callUri);
            debugPrint('[SOS] Call initiated ✅');
          }
        } catch (e) {
          debugPrint('[SOS] Call error (continuing): $e');
        }
      }

      // 6. Start recording (non-blocking)
      debugPrint('[SOS] Step 5: Starting recording...');
      try {
        await _recordingService.initialize();
        await _recordingService.startRecording(alertId);
        debugPrint('[SOS] Recording started ✅');
      } catch (e) {
        debugPrint('[SOS] Recording error (continuing): $e');
      }

      // 7. Start location tracking
      debugPrint('[SOS] Step 6: Starting location tracking...');
      try {
        _locationService.startTracking();
        debugPrint('[SOS] Location tracking started ✅');
      } catch (e) {
        debugPrint('[SOS] Tracking error: $e');
      }

      _isSending = false;
      notifyListeners();
      debugPrint('[SOS] ✅ SOS flow complete!');
      return alert;
    } catch (e) {
      debugPrint('[SOS] ❌ Critical error: $e');
      _lastError = e.toString();
      _isSending = false;
      notifyListeners();
      return null;
    }
  }

  Future<void> stopSos() async {
    if (_activeAlert != null) {
      try {
        await _recordingService.stopRecording();
      } catch (e) {
        debugPrint('[SOS] Stop recording error: $e');
      }

      _locationService.stopTracking();

      try {
        await _databaseService.updateAlert(_activeAlert!.id, {
          'status': AlertStatus.expired.name,
          'recording_urls': _recordingService.uploadedUrls,
        });
      } catch (e) {
        debugPrint('[SOS] Error updating alert: $e');
      }

      _activeAlert = null;
      notifyListeners();
    }
  }

  String _anonymizeName(String fullName) {
    if (fullName.isEmpty) return 'Anonymous';
    final parts = fullName.split(' ');
    if (parts.length == 1) return '${parts[0][0]}***';
    return '${parts[0][0]}*** ${parts.last[0]}***';
  }
}
