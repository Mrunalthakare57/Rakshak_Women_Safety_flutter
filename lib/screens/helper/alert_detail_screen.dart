import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../config/app_theme.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../services/location_service.dart';
import '../../models/sos_alert.dart';

class AlertDetailScreen extends StatelessWidget {
  final SosAlert alert;

  const AlertDetailScreen({super.key, required this.alert});

  @override
  Widget build(BuildContext context) {
    final location = context.read<LocationService>();
    final myLat = location.latitude ?? 0;
    final myLng = location.longitude ?? 0;
    final distance = DatabaseService.distanceKm(
      myLat,
      myLng,
      alert.latitude,
      alert.longitude,
    );

    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text(
          'Alert Details',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: AppTheme.surfaceDark,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Map
            SizedBox(
              height: 250,
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: LatLng(alert.latitude, alert.longitude),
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
                        point: LatLng(alert.latitude, alert.longitude),
                        width: 50,
                        height: 50,
                        child: const Icon(
                          Icons.sos,
                          color: Colors.red,
                          size: 40,
                        ),
                      ),
                      if (myLat != 0)
                        Marker(
                          point: LatLng(myLat, myLng),
                          width: 40,
                          height: 40,
                          child: const Icon(
                            Icons.person_pin_circle,
                            color: Colors.blue,
                            size: 30,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // Alert info
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _infoRow(Icons.person, 'Name', alert.userName ?? 'Anonymous'),
                  _infoRow(
                    Icons.access_time,
                    'Time',
                    _formatTime(alert.timestamp),
                  ),
                  _infoRow(
                    Icons.straighten,
                    'Distance',
                    '${distance.toStringAsFixed(1)} km',
                  ),
                  _infoRow(Icons.touch_app, 'Trigger', alert.triggerType.name),
                  if (alert.bloodType != null)
                    _infoRow(Icons.bloodtype, 'Blood', alert.bloodType!),
                  if (alert.medicalConditions != null)
                    _infoRow(
                      Icons.medical_information,
                      'Medical',
                      alert.medicalConditions!,
                    ),
                  if (alert.allergies != null)
                    _infoRow(Icons.warning, 'Allergies', alert.allergies!),
                ],
              ),
            ),

            // Respond button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: () => _respondToAlert(context),
                  icon: const Icon(Icons.shield, color: Colors.white),
                  label: const Text(
                    'RESPOND TO ALERT',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryPink,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _respondToAlert(BuildContext context) async {
    final auth = context.read<AuthService>();
    final db = context.read<DatabaseService>();

    if (auth.uid != null) {
      await db.respondToAlert(alert.id, auth.uid!);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ You are responding to this alert!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop();
      }
    }
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryPink, size: 22),
          const SizedBox(width: 12),
          Text(
            '$label: ',
            style: const TextStyle(
              color: Colors.grey,
              fontWeight: FontWeight.w500,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.white, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ${diff.inMinutes % 60}m ago';
  }
}
