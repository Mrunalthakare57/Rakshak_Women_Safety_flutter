import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_model.dart';
import '../models/sos_alert.dart';
import '../models/country_config.dart';

/// Database service using Supabase PostgreSQL (free).
class DatabaseService {
  final SupabaseClient _db = Supabase.instance.client;

  // ─── User Operations ────────────────────────────────────────

  Future<void> saveUser(UserModel user) async {
    await _db.from('users').upsert(user.toMap());
  }

  Future<UserModel?> getUser(String uid) async {
    try {
      final data = await _db
          .from('users')
          .select()
          .eq('uid', uid)
          .maybeSingle();
      if (data != null) return UserModel.fromMap(data);
      return null;
    } catch (e) {
      debugPrint('Error getting user: $e');
      return null;
    }
  }

  Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    await _db.from('users').update(data).eq('uid', uid);
  }

  // ─── Alert Operations ───────────────────────────────────────

  Future<void> createAlert(SosAlert alert) async {
    await _db.from('alerts').insert(alert.toMap());
  }

  Future<void> updateAlert(String alertId, Map<String, dynamic> data) async {
    await _db.from('alerts').update(data).eq('id', alertId);
  }

  /// Realtime stream of active alerts.
  /// NOTE: Supabase .stream() does NOT support .order() — we sort client-side.
  Stream<List<SosAlert>> activeAlertsStream() {
    return _db
        .from('alerts')
        .stream(primaryKey: ['id'])
        .eq('status', 'active')
        .map((list) {
          final alerts = list.map((m) => SosAlert.fromMap(m)).toList();
          alerts.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          return alerts;
        });
  }

  Future<List<SosAlert>> getActiveAlerts() async {
    final data = await _db
        .from('alerts')
        .select()
        .eq('status', 'active')
        .order('timestamp', ascending: false);
    return data.map((m) => SosAlert.fromMap(m)).toList();
  }

  Future<SosAlert?> getAlert(String alertId) async {
    final data = await _db
        .from('alerts')
        .select()
        .eq('id', alertId)
        .maybeSingle();
    if (data != null) return SosAlert.fromMap(data);
    return null;
  }

  Future<void> respondToAlert(String alertId, String responderId) async {
    await _db
        .from('alerts')
        .update({
          'status': AlertStatus.responded.name,
          'responder_id': responderId,
        })
        .eq('id', alertId);
  }

  // ─── Helper Operations ──────────────────────────────────────

  Future<List<UserModel>> getNearbyHelpers({
    required double lat,
    required double lng,
    required double radiusKm,
  }) async {
    final latDelta = radiusKm / 111.0;
    final lngDelta = radiusKm / (111.0 * 0.85);

    try {
      final data = await _db
          .from('users')
          .select()
          .eq('mode', 'helper')
          .eq('helper_available', true)
          .eq('approved', true)
          .gte('last_lat', lat - latDelta)
          .lte('last_lat', lat + latDelta)
          .gte('last_lng', lng - lngDelta)
          .lte('last_lng', lng + lngDelta);
      return data.map((m) => UserModel.fromMap(m)).toList();
    } catch (e) {
      debugPrint('Error getting nearby helpers: $e');
      return [];
    }
  }

  // ─── Notification Operations ────────────────────────────────

  /// Realtime stream of notifications for a user.
  /// NOTE: Supabase .stream() does NOT support .order() — we sort client-side.
  Stream<List<Map<String, dynamic>>> notificationsStream(String userId) {
    return _db
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .map((list) {
          list.sort((a, b) {
            final aTime = a['created_at'] ?? '';
            final bTime = b['created_at'] ?? '';
            return bTime.compareTo(aTime);
          });
          return list;
        });
  }

  Future<void> createNotification({
    required String userId,
    required String title,
    required String body,
    required String type,
    Map<String, dynamic>? data,
  }) async {
    await _db.from('notifications').insert({
      'user_id': userId,
      'title': title,
      'body': body,
      'type': type,
      'data': data,
      'read': false,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> markNotificationRead(String notificationId) async {
    await _db
        .from('notifications')
        .update({'read': true})
        .eq('id', notificationId);
  }

  // ─── Country Config ─────────────────────────────────────────

  Future<CountryConfig?> getCountryConfig(String countryCode) async {
    try {
      final data = await _db
          .from('country_configs')
          .select()
          .eq('country_code', countryCode)
          .maybeSingle();
      if (data != null) return CountryConfig.fromMap(data);
      return null;
    } catch (e) {
      debugPrint('Error getting country config: $e');
      return null;
    }
  }

  // ─── Distance Calculation (Haversine) ───────────────────────

  static double distanceKm(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0;
    final dLat = _toRad(lat2 - lat1);
    final dLng = _toRad(lng2 - lng1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRad(lat1)) *
            math.cos(_toRad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return r * c;
  }

  static double _toRad(double deg) => deg * math.pi / 180;
}
