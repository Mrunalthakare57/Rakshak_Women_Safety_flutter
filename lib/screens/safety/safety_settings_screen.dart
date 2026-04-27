import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../models/emergency_contact.dart';

class SafetySettingsScreen extends StatefulWidget {
  const SafetySettingsScreen({super.key});

  @override
  State<SafetySettingsScreen> createState() => _SafetySettingsScreenState();
}

class _SafetySettingsScreenState extends State<SafetySettingsScreen> {
  bool _shakeDetection = true;
  bool _dropDetection = true;
  bool _volumeTrigger = true;
  double _shakeSensitivity = 0.5;
  int _countdownDuration = 10;
  List<EmergencyContact> _contacts = [];
  bool _isLoading = true;
  final TextEditingController _pinCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final auth = context.read<AuthService>();
    if (auth.uid != null) {
      final db = context.read<DatabaseService>();
      final user = await db.getUser(auth.uid!);
      if (user != null && mounted) {
        setState(() {
          _shakeDetection = user.motionEnabled;
          _shakeSensitivity = user.shakeSensitivity;
          _contacts = List.from(user.emergencyContacts);
          if (user.pin != null && user.pin!.isNotEmpty) {
            _pinCtrl.text = user.pin!;
          }
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } else {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text(
          'Safety Settings',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: AppTheme.surfaceDark,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _sectionHeader('SOS Triggers'),
                _switchTile(
                  'Shake Detection',
                  'Trigger SOS by shaking phone',
                  _shakeDetection,
                  (v) => setState(() => _shakeDetection = v),
                ),
                _switchTile(
                  'Drop Detection',
                  'Trigger SOS when phone is dropped',
                  _dropDetection,
                  (v) => setState(() => _dropDetection = v),
                ),
                _switchTile(
                  'Volume Button',
                  'Press volume 3x to trigger SOS',
                  _volumeTrigger,
                  (v) => setState(() => _volumeTrigger = v),
                ),

                const SizedBox(height: 16),
                _sectionHeader('Shake Sensitivity'),
                Slider(
                  value: _shakeSensitivity,
                  onChanged: (v) => setState(() => _shakeSensitivity = v),
                  activeColor: AppTheme.primaryPink,
                  inactiveColor: Colors.grey[700],
                  divisions: 10,
                  label: '${(_shakeSensitivity * 100).round()}%',
                ),

                const SizedBox(height: 16),
                _sectionHeader('Countdown Duration'),
                _countdownSelector(),

                const SizedBox(height: 24),
                _sectionHeader('SOS Cancel PIN'),
                _pinSetupField(),

                const SizedBox(height: 24),
                _sectionHeader('Emergency Contacts'),

                // Existing contacts list
                ..._contacts.asMap().entries.map((entry) {
                  final i = entry.key;
                  final c = entry.value;
                  return Card(
                    color: AppTheme.surfaceDark,
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppTheme.primaryPink,
                        child: Text(
                          c.name.isNotEmpty ? c.name[0].toUpperCase() : '?',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      title: Text(
                        c.name,
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        '${c.phone} • ${c.relation}',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () {
                          setState(() => _contacts.removeAt(i));
                        },
                      ),
                    ),
                  );
                }),

                // Add contact button
                OutlinedButton.icon(
                  onPressed: _showAddContactDialog,
                  icon: const Icon(Icons.add, color: AppTheme.primaryPink),
                  label: const Text(
                    'Add Emergency Contact',
                    style: TextStyle(color: AppTheme.primaryPink),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppTheme.primaryPink),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),

                const SizedBox(height: 24),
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

  void _showAddContactDialog() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final relationCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: const Text(
          'Add Emergency Contact',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDecor('Name', Icons.person),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              style: const TextStyle(color: Colors.white),
              keyboardType: TextInputType.phone,
              decoration: _inputDecor('Phone (with country code)', Icons.phone),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: relationCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDecor(
                'Relation (e.g. Mother)',
                Icons.family_restroom,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty ||
                  phoneCtrl.text.trim().isEmpty) {
                return;
              }
              setState(() {
                _contacts.add(
                  EmergencyContact(
                    name: nameCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
                    relation: relationCtrl.text.trim(),
                  ),
                );
              });
              Navigator.of(ctx).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryPink,
            ),
            child: const Text('Add', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecor(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.grey),
      prefixIcon: Icon(icon, color: AppTheme.primaryPink, size: 20),
      filled: true,
      fillColor: AppTheme.surfaceDark,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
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

  Widget _countdownSelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [3, 5, 10].map((seconds) {
        final isSelected = _countdownDuration == seconds;
        return ChoiceChip(
          label: Text('${seconds}s'),
          selected: isSelected,
          onSelected: (_) => setState(() => _countdownDuration = seconds),
          selectedColor: AppTheme.primaryPink,
          labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.grey),
          backgroundColor: AppTheme.surfaceDark,
        );
      }).toList(),
    );
  }

  Widget _pinSetupField() {
    return Card(
      color: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Set a 4-digit PIN to cancel SOS during countdown',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pinCtrl,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                letterSpacing: 12,
              ),
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
              decoration: InputDecoration(
                hintText: '• • • •',
                hintStyle: TextStyle(color: Colors.grey[600]),
                counterText: '',
                filled: true,
                fillColor: AppTheme.backgroundDark,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _saveSettings() async {
    final auth = context.read<AuthService>();
    final db = context.read<DatabaseService>();
    if (auth.uid != null) {
      await db.updateUser(auth.uid!, {
        'motion_enabled': _shakeDetection || _dropDetection,
        'shake_sensitivity': _shakeSensitivity,
        'emergency_contacts': _contacts.map((c) => c.toMap()).toList(),
        'pin': _pinCtrl.text.trim(),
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
