import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_theme.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    final db = context.read<DatabaseService>();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppTheme.backgroundDark,
        appBar: AppBar(
          title: const Text(
            'Notifications',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: AppTheme.surfaceDark,
          elevation: 0,
          bottom: TabBar(
            indicatorColor: AppTheme.primaryPink,
            labelColor: AppTheme.primaryPink,
            unselectedLabelColor: Colors.grey,
            tabs: const [
              Tab(text: 'All'),
              Tab(text: 'Unread'),
            ],
          ),
        ),
        body: auth.uid == null
            ? const Center(
                child: Text(
                  'Please log in',
                  style: TextStyle(color: Colors.grey),
                ),
              )
            : TabBarView(
                children: [
                  _notificationList(db, auth.uid!, showAll: true),
                  _notificationList(db, auth.uid!, showAll: false),
                ],
              ),
      ),
    );
  }

  Widget _notificationList(
    DatabaseService db,
    String userId, {
    required bool showAll,
  }) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: db.notificationsStream(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        var notifications = snapshot.data ?? [];
        if (!showAll) {
          notifications = notifications
              .where((n) => n['read'] != true)
              .toList();
        }

        if (notifications.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.notifications_none,
                  size: 64,
                  color: Colors.grey[600],
                ),
                const SizedBox(height: 16),
                Text(
                  showAll ? 'No notifications yet' : 'All caught up!',
                  style: const TextStyle(color: Colors.grey, fontSize: 16),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: notifications.length,
          itemBuilder: (context, index) {
            final n = notifications[index];
            final isRead = n['read'] == true;
            return Card(
              color: isRead
                  ? AppTheme.surfaceDark
                  : AppTheme.primaryPink.withValues(alpha: 0.1),
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: isRead
                      ? Colors.grey[700]
                      : AppTheme.primaryPink,
                  child: Icon(
                    _iconForType(n['type']),
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                title: Text(
                  n['title'] ?? 'Notification',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  n['body'] ?? '',
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: !isRead
                    ? Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppTheme.primaryPink,
                          shape: BoxShape.circle,
                        ),
                      )
                    : null,
                onTap: () {
                  if (!isRead && n['id'] != null) {
                    db.markNotificationRead(n['id'].toString());
                  }
                },
              ),
            );
          },
        );
      },
    );
  }

  IconData _iconForType(String? type) {
    switch (type) {
      case 'alert':
        return Icons.sos;
      case 'response':
        return Icons.shield;
      case 'system':
        return Icons.info;
      default:
        return Icons.notifications;
    }
  }
}
