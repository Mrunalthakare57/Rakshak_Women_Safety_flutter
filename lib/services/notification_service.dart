import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Notification service using Supabase Realtime (free).
/// Replaces Firebase Cloud Messaging — works for in-app live alerts.
class NotificationService extends ChangeNotifier {
  RealtimeChannel? _alertChannel;
  RealtimeChannel? _notificationChannel;
  final List<Map<String, dynamic>> _pendingAlerts = [];

  List<Map<String, dynamic>> get pendingAlerts =>
      List.unmodifiable(_pendingAlerts);

  /// Subscribe to real-time alert broadcasts (for helpers)
  void subscribeToAlerts({
    required String country,
    required Function(Map<String, dynamic> alert) onNewAlert,
  }) {
    final client = Supabase.instance.client;

    _alertChannel = client
        .channel('alerts:$country')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'alerts',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'country',
            value: country,
          ),
          callback: (payload) {
            final newAlert = payload.newRecord;
            if (newAlert['status'] == 'active') {
              _pendingAlerts.insert(0, newAlert);
              notifyListeners();
              onNewAlert(newAlert);
            }
          },
        )
        .subscribe();
  }

  /// Subscribe to personal notifications
  void subscribeToNotifications({
    required String userId,
    required Function(Map<String, dynamic> notification) onNotification,
  }) {
    final client = Supabase.instance.client;

    _notificationChannel = client
        .channel('notifications:$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (payload) {
            onNotification(payload.newRecord);
            notifyListeners();
          },
        )
        .subscribe();
  }

  /// Unsubscribe from all channels
  void unsubscribeAll() {
    _alertChannel?.unsubscribe();
    _notificationChannel?.unsubscribe();
    _alertChannel = null;
    _notificationChannel = null;
  }

  /// Clear pending alerts
  void clearPendingAlerts() {
    _pendingAlerts.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    unsubscribeAll();
    super.dispose();
  }
}
