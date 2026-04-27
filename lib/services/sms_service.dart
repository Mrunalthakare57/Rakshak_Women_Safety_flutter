import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

/// SMS service — sends SMS silently in the background using
/// Android's native SmsManager via platform channel.
/// No user interaction required. No third-party API.
class SmsService {
  static const MethodChannel _channel = MethodChannel('com.example.women/sms');

  /// Request SMS permission
  Future<bool> requestPermission() async {
    final status = await Permission.sms.request();
    return status.isGranted;
  }

  /// Send a single SMS in the background (no UI opened)
  Future<bool> sendSms({required String phone, required String message}) async {
    try {
      final result = await _channel.invokeMethod('sendSms', {
        'phone': phone,
        'message': message,
      });
      debugPrint('[SMS] Sent to $phone: success=$result');
      return result == true;
    } catch (e) {
      debugPrint('[SMS] Error sending to $phone: $e');
      return false;
    }
  }

  /// Send SOS SMS to a single phone number
  Future<bool> sendSos({
    required String phone,
    required double lat,
    required double lng,
    String? name,
  }) async {
    final mapsLink = 'https://maps.google.com/?q=$lat,$lng';
    final message =
        '🆘 EMERGENCY SOS from ${name ?? "SafeHer User"}!\n'
        '📍 Location: $mapsLink\n'
        '⏰ Time: ${DateTime.now()}\n'
        'Please respond immediately!';

    return sendSms(phone: phone, message: message);
  }

  /// Send SOS to multiple contacts in the background
  Future<void> sendToContacts({
    required List<String> phones,
    required double lat,
    required double lng,
    String? name,
  }) async {
    // Request permission first
    await requestPermission();

    for (final phone in phones) {
      if (phone.trim().isNotEmpty) {
        await sendSos(phone: phone.trim(), lat: lat, lng: lng, name: name);
      }
    }
  }
}
