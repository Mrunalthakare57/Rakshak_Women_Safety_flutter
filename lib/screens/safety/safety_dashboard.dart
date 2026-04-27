import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../config/app_theme.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../services/location_service.dart';
import '../../services/sos_service.dart';
import '../../services/sensor_service.dart';
import '../../models/sos_alert.dart';
import '../../models/user_model.dart';
import '../../widgets/sos_button.dart';
import '../../widgets/sos_countdown_dialog.dart';

class SafetyDashboard extends StatefulWidget {
  const SafetyDashboard({super.key});

  @override
  State<SafetyDashboard> createState() => _SafetyDashboardState();
}

class _SafetyDashboardState extends State<SafetyDashboard> {
  UserModel? _user;
  final MapController _mapController = MapController();
  bool _sensorsActive = false;

  @override
  void initState() {
    super.initState();
    _loadUser();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LocationService>().getCurrentLocation();
      _autoStartSensors();
    });
  }

  @override
  void dispose() {
    // Don't stop sensors on dispose — they should keep running in background
    super.dispose();
  }

  Future<void> _loadUser() async {
    final auth = context.read<AuthService>();
    if (auth.uid != null) {
      final db = context.read<DatabaseService>();
      final user = await db.getUser(auth.uid!);
      if (mounted) setState(() => _user = user);
    }
  }

  /// Auto-start shake, drop, and volume detection when dashboard loads
  void _autoStartSensors() {
    final sensor = context.read<SensorService>();
    if (!sensor.isListening) {
      sensor.onShakeDetected = () => _onSosTrigger(TriggerType.shake);
      sensor.onDropDetected = () => _onSosTrigger(TriggerType.drop);
      sensor.onVolumeTriggered = () => _onSosTrigger(TriggerType.volume);
      sensor.startListening();
      setState(() => _sensorsActive = true);
    }
  }

  void _toggleSensors() {
    final sensor = context.read<SensorService>();
    if (sensor.isListening) {
      sensor.stopListening();
      setState(() => _sensorsActive = false);
    } else {
      _autoStartSensors();
    }
  }

  void _onSosTrigger(TriggerType trigger) {
    // Prevent triggering if dialog is already showing
    if (!mounted) return;

    final sosService = context.read<SosService>();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => SosCountdownDialog(
        onComplete: () async {
          if (_user != null) {
            await sosService.sendSos(user: _user!, trigger: trigger);
            if (mounted) {
              Navigator.of(context).pushNamed('/help-incoming');
            }
          }
        },
        onCancel: () => sosService.cancelCountdown(),
        userPin: _user?.pin,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: Text(
          'SafeHer',
          style: TextStyle(
            color: AppTheme.primaryPink,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppTheme.surfaceDark,
        elevation: 0,
        actions: [
          Consumer<SensorService>(
            builder: (_, sensor, __) => IconButton(
              icon: Icon(
                sensor.isListening ? Icons.sensors : Icons.sensors_off,
                color: sensor.isListening ? AppTheme.primaryPink : Colors.grey,
              ),
              tooltip: sensor.isListening
                  ? 'Sensors ON (shake, drop, volume)'
                  : 'Sensors OFF — tap to enable',
              onPressed: _toggleSensors,
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          // Map
          Consumer<LocationService>(
            builder: (_, location, __) {
              final lat = location.latitude ?? 28.6139;
              final lng = location.longitude ?? 77.2090;
              return FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: LatLng(lat, lng),
                  initialZoom: 15.0,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.women',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: LatLng(lat, lng),
                        width: 40,
                        height: 40,
                        child: const Icon(
                          Icons.my_location,
                          color: AppTheme.primaryPink,
                          size: 30,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),

          // Active sensor indicator
          if (_sensorsActive)
            Positioned(
              top: 8,
              left: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.green.withValues(alpha: 0.5),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.sensors, color: Colors.green, size: 14),
                    SizedBox(width: 4),
                    Text(
                      'Sensors active',
                      style: TextStyle(color: Colors.green, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),

          // SOS button overlay
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Center(
              child: SosButton(
                onPressed: () => _onSosTrigger(TriggerType.button),
              ),
            ),
          ),

          // Quick triggers
          Positioned(
            top: 16,
            right: 16,
            child: Column(
              children: [
                _quickTriggerButton(
                  Icons.phone,
                  'Fake Call',
                  () => _onSosTrigger(TriggerType.fakeCall),
                ),
                const SizedBox(height: 8),
                _quickTriggerButton(
                  Icons.timer,
                  'Timer',
                  () => _onSosTrigger(TriggerType.timer),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickTriggerButton(IconData icon, String label, VoidCallback onTap) {
    return Material(
      color: AppTheme.surfaceDark.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: AppTheme.primaryPink, size: 20),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
