import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';

class HelperSettingsScreen extends StatefulWidget {
  const HelperSettingsScreen({super.key});

  @override
  State<HelperSettingsScreen> createState() => _HelperSettingsScreenState();
}

class _HelperSettingsScreenState extends State<HelperSettingsScreen> {
  bool _available = true;
  double _radius = 5.0;
  bool _soundAlerts = true;
  bool _vibrationAlerts = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text(
          'Helper Settings',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: AppTheme.surfaceDark,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionHeader('Availability'),
          Card(
            color: AppTheme.surfaceDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: SwitchListTile(
              title: const Text(
                'Available to Help',
                style: TextStyle(color: Colors.white),
              ),
              subtitle: Text(
                _available ? 'You will receive nearby alerts' : 'Alerts paused',
                style: const TextStyle(color: Colors.grey),
              ),
              value: _available,
              onChanged: (v) => setState(() => _available = v),
              activeColor: AppTheme.primaryPink,
            ),
          ),

          const SizedBox(height: 20),
          _sectionHeader('Alert Radius: ${_radius.toStringAsFixed(1)} km'),
          Slider(
            value: _radius,
            min: 1,
            max: 20,
            divisions: 19,
            onChanged: (v) => setState(() => _radius = v),
            activeColor: AppTheme.primaryPink,
            inactiveColor: Colors.grey[700],
            label: '${_radius.toStringAsFixed(1)} km',
          ),

          const SizedBox(height: 20),
          _sectionHeader('Notifications'),
          _switchTile(
            'Sound Alerts',
            'Play sound for new alerts',
            _soundAlerts,
            (v) => setState(() => _soundAlerts = v),
          ),
          _switchTile(
            'Vibration',
            'Vibrate for new alerts',
            _vibrationAlerts,
            (v) => setState(() => _vibrationAlerts = v),
          ),

          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _saveSettings,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryPink,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Save Settings',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          color: AppTheme.primaryPink,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _switchTile(
    String title,
    String subtitle,
    bool value,
    Function(bool) onChanged,
  ) {
    return Card(
      color: AppTheme.surfaceDark,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: SwitchListTile(
        title: Text(title, style: const TextStyle(color: Colors.white)),
        subtitle: Text(subtitle, style: const TextStyle(color: Colors.grey)),
        value: value,
        onChanged: onChanged,
        activeColor: AppTheme.primaryPink,
      ),
    );
  }

  void _saveSettings() async {
    final auth = context.read<AuthService>();
    final db = context.read<DatabaseService>();
    if (auth.uid != null) {
      await db.updateUser(auth.uid!, {
        'helper_available': _available,
        'helper_radius': _radius,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Settings saved!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }
}
