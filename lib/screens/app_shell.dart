import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_theme.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../models/user_model.dart';
import 'safety/safety_dashboard.dart';
import 'helper/helper_dashboard.dart';
import 'notifications_screen.dart';
import 'safety/safety_settings_screen.dart';
import 'helper/helper_settings_screen.dart';
import 'profile_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;
  UserModel? _user;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final auth = context.read<AuthService>();
    if (auth.uid != null) {
      final db = context.read<DatabaseService>();
      final user = await db.getUser(auth.uid!);
      if (mounted) {
        setState(() => _user = user);
      }
    }
  }

  bool get _isHelper => _user?.mode == 'helper';

  List<Widget> get _screens {
    if (_isHelper) {
      return const [
        HelperDashboard(),
        NotificationsScreen(),
        HelperSettingsScreen(),
        ProfileScreen(),
      ];
    }
    return const [
      SafetyDashboard(),
      NotificationsScreen(),
      SafetySettingsScreen(),
      ProfileScreen(),
    ];
  }

  List<BottomNavigationBarItem> get _navItems {
    if (_isHelper) {
      return const [
        BottomNavigationBarItem(icon: Icon(Icons.shield), label: 'Respond'),
        BottomNavigationBarItem(
          icon: Icon(Icons.notifications),
          label: 'Alerts',
        ),
        BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
        BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
      ];
    }
    return const [
      BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
      BottomNavigationBarItem(icon: Icon(Icons.notifications), label: 'Alerts'),
      BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
      BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (_user == null) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundDark,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        backgroundColor: AppTheme.surfaceDark,
        indicatorColor: AppTheme.primaryPink.withValues(alpha: 0.2),
        destinations: _navItems
            .map(
              (item) =>
                  NavigationDestination(icon: item.icon, label: item.label!),
            )
            .toList(),
      ),
    );
  }
}
