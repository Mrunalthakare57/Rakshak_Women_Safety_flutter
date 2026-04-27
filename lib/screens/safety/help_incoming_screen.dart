import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../config/app_theme.dart';
import '../../services/location_service.dart';
import '../../services/sos_service.dart';

class HelpIncomingScreen extends StatelessWidget {
  const HelpIncomingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text(
          'Help is Coming',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: AppTheme.surfaceDark,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          // Status bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: AppTheme.primaryPink.withValues(alpha: 0.2),
            child: Row(
              children: [
                Consumer<SosService>(
                  builder: (_, sos, __) {
                    if (sos.isSending) {
                      return const Row(
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation(
                                AppTheme.primaryPink,
                              ),
                            ),
                          ),
                          SizedBox(width: 12),
                          Text(
                            '📡 Sending alert & SMS...',
                            style: TextStyle(color: Colors.white, fontSize: 16),
                          ),
                        ],
                      );
                    }
                    if (sos.activeAlert != null) {
                      return const Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: Colors.green,
                            size: 24,
                          ),
                          SizedBox(width: 12),
                          Text(
                            '✅ Alert sent • SMS delivered • Recording',
                            style: TextStyle(color: Colors.white, fontSize: 14),
                          ),
                        ],
                      );
                    }
                    if (sos.lastError != null) {
                      return Row(
                        children: [
                          const Icon(Icons.error, color: Colors.red, size: 24),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '❌ Error: ${sos.lastError}',
                              style: const TextStyle(
                                color: Colors.red,
                                fontSize: 14,
                              ),
                              maxLines: 2,
                            ),
                          ),
                        ],
                      );
                    }
                    return const Row(
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(
                              AppTheme.primaryPink,
                            ),
                          ),
                        ),
                        SizedBox(width: 12),
                        Text(
                          '⏳ Preparing alert...',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),

          // Map showing user's location
          Expanded(
            child: Consumer<LocationService>(
              builder: (_, location, __) {
                final lat = location.latitude ?? 28.6139;
                final lng = location.longitude ?? 77.2090;
                return FlutterMap(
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
                          width: 50,
                          height: 50,
                          child: const Icon(
                            Icons.sos,
                            color: Colors.red,
                            size: 40,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),

          // Stop SOS button
          Padding(
            padding: const EdgeInsets.all(24),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () async {
                  final sos = context.read<SosService>();
                  await sos.stopSos();
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'STOP SOS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
