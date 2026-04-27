import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/app_theme.dart';
import 'config/app_router.dart';
import 'config/supabase_config.dart';
import 'services/auth_service.dart';
import 'services/database_service.dart';
import 'services/location_service.dart';
import 'services/notification_service.dart';
import 'services/sms_service.dart';
import 'services/recording_service.dart';
import 'services/sensor_service.dart';
import 'services/sos_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock orientation to portrait
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // System overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppTheme.surfaceDark,
    ),
  );

  // Initialize Supabase
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  runApp(const SafeHerApp());
}

class SafeHerApp extends StatelessWidget {
  const SafeHerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final databaseService = DatabaseService();
    final locationService = LocationService();
    final smsService = SmsService();
    final recordingService = RecordingService();
    final notificationService = NotificationService();

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        Provider<DatabaseService>.value(value: databaseService),
        ChangeNotifierProvider<LocationService>.value(value: locationService),
        ChangeNotifierProvider<NotificationService>.value(
          value: notificationService,
        ),
        Provider<SmsService>.value(value: smsService),
        ChangeNotifierProvider<RecordingService>.value(value: recordingService),
        ChangeNotifierProvider(create: (_) => SensorService()),
        ChangeNotifierProvider(
          create: (_) => SosService(
            databaseService: databaseService,
            locationService: locationService,
            smsService: smsService,
            recordingService: recordingService,
            notificationService: notificationService,
          ),
        ),
      ],
      child: MaterialApp(
        title: 'Rakshak',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        initialRoute: AppRouter.splash,
        onGenerateRoute: AppRouter.generateRoute,
      ),
    );
  }
}
