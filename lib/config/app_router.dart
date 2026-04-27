import 'package:flutter/material.dart';
import '../screens/auth/splash_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/registration_screen.dart';
import '../screens/app_shell.dart';
import '../screens/safety/safety_dashboard.dart';
import '../screens/safety/help_incoming_screen.dart';
import '../screens/helper/helper_dashboard.dart';
import '../screens/helper/alert_detail_screen.dart';
import '../models/sos_alert.dart';

class AppRouter {
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String safetyDashboard = '/safety';
  static const String helpIncoming = '/help-incoming';
  static const String helperDashboard = '/helper';
  static const String alertDetail = '/alert-detail';

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return _buildRoute(const SplashScreen());
      case login:
        return _buildRoute(const LoginScreen());
      case register:
        return _buildRoute(const RegistrationScreen());
      case home:
        return _buildRoute(const AppShell());
      case safetyDashboard:
        return _buildRoute(const SafetyDashboard());
      case helpIncoming:
        return _buildRoute(const HelpIncomingScreen());
      case helperDashboard:
        return _buildRoute(const HelperDashboard());
      case alertDetail:
        final alert = settings.arguments as SosAlert;
        return _buildRoute(AlertDetailScreen(alert: alert));
      default:
        return _buildRoute(const SplashScreen());
    }
  }

  static MaterialPageRoute _buildRoute(Widget screen) {
    return MaterialPageRoute(builder: (_) => screen);
  }
}
