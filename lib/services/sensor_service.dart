import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

class SensorService extends ChangeNotifier {
  StreamSubscription<AccelerometerEvent>? _accelSubscription;
  StreamSubscription? _volumeSubscription;
  bool _isListening = false;
  double _shakeSensitivity = 11.0; // lowered from 15 — more sensitive
  bool _shakeEnabled = true;
  bool _dropEnabled = true;
  bool _volumeEnabled = true;

  // Callbacks
  Function? onShakeDetected;
  Function? onDropDetected;
  Function? onVolumeTriggered;

  bool get isListening => _isListening;
  double get shakeSensitivity => _shakeSensitivity;

  // Shake detection state
  int _shakeCount = 0;
  DateTime _lastShakeTime = DateTime.now();
  static const int _shakeCountThreshold = 2; // lowered from 3 — faster trigger
  static const Duration _shakeResetDuration = Duration(seconds: 3);

  // Drop detection state
  DateTime? _freeFallStart;
  static const Duration _freeFallThreshold = Duration(
    milliseconds: 150,
  ); // lowered from 300ms

  // Volume button detection state
  int _volumePressCount = 0;
  DateTime _lastVolumePress = DateTime.now();
  static const int _volumePressThreshold = 3; // 3 rapid presses
  static const Duration _volumeResetDuration = Duration(seconds: 2);

  // Global cooldown to prevent repeated triggers
  DateTime _lastTriggerTime = DateTime(2000);
  static const Duration _triggerCooldown = Duration(seconds: 10);

  // Platform channel for volume keys
  static const EventChannel _volumeChannel = EventChannel(
    'com.example.women/volume_keys',
  );

  void configure({
    double? sensitivity,
    bool? shakeEnabled,
    bool? dropEnabled,
    bool? volumeEnabled,
  }) {
    if (sensitivity != null) _shakeSensitivity = sensitivity;
    if (shakeEnabled != null) _shakeEnabled = shakeEnabled;
    if (dropEnabled != null) _dropEnabled = dropEnabled;
    if (volumeEnabled != null) _volumeEnabled = volumeEnabled;
    notifyListeners();
  }

  /// Start listening to all sensors (accelerometer + volume keys)
  void startListening() {
    if (_isListening) return;
    _isListening = true;

    // Accelerometer for shake + drop
    _accelSubscription = accelerometerEventStream(
      samplingPeriod: const Duration(milliseconds: 50), // faster sampling
    ).listen(_onAccelerometerEvent);

    // Volume key events from platform channel
    _volumeSubscription = _volumeChannel.receiveBroadcastStream().listen(
      _onVolumeKeyEvent,
      onError: (e) {
        debugPrint('[Sensor] Volume channel error: $e');
      },
    );

    debugPrint(
      '[Sensor] Started listening — shake: $_shakeEnabled, drop: $_dropEnabled, volume: $_volumeEnabled',
    );
    notifyListeners();
  }

  bool _canTrigger() {
    return DateTime.now().difference(_lastTriggerTime) > _triggerCooldown;
  }

  void _markTriggered() {
    _lastTriggerTime = DateTime.now();
  }

  void _onAccelerometerEvent(AccelerometerEvent event) {
    final double magnitude = sqrt(
      event.x * event.x + event.y * event.y + event.z * event.z,
    );

    // --- Shake detection ---
    if (_shakeEnabled && magnitude > _shakeSensitivity) {
      final now = DateTime.now();
      if (now.difference(_lastShakeTime) > _shakeResetDuration) {
        _shakeCount = 0;
      }
      _shakeCount++;
      _lastShakeTime = now;

      debugPrint(
        '[Sensor] Shake impulse #$_shakeCount (magnitude: ${magnitude.toStringAsFixed(1)})',
      );

      if (_shakeCount >= _shakeCountThreshold && _canTrigger()) {
        _shakeCount = 0;
        _markTriggered();
        debugPrint('[Sensor] 🔴 SHAKE DETECTED — triggering SOS!');
        onShakeDetected?.call();
      }
    }

    // --- Drop/free-fall detection ---
    if (_dropEnabled) {
      if (magnitude < 2.5) {
        // Near zero-g → free fall
        _freeFallStart ??= DateTime.now();
        if (DateTime.now().difference(_freeFallStart!) > _freeFallThreshold &&
            _canTrigger()) {
          _freeFallStart = null;
          _markTriggered();
          debugPrint('[Sensor] 🔴 DROP DETECTED — triggering SOS!');
          onDropDetected?.call();
        }
      } else {
        _freeFallStart = null;
      }
    }
  }

  void _onVolumeKeyEvent(dynamic event) {
    if (!_volumeEnabled || !_canTrigger()) return;

    final now = DateTime.now();
    if (now.difference(_lastVolumePress) > _volumeResetDuration) {
      _volumePressCount = 0;
    }
    _volumePressCount++;
    _lastVolumePress = now;

    debugPrint('[Sensor] Volume key pressed #$_volumePressCount ($event)');

    if (_volumePressCount >= _volumePressThreshold) {
      _volumePressCount = 0;
      _markTriggered();
      debugPrint('[Sensor] 🔴 VOLUME TRIGGER — 3 rapid presses detected!');
      onVolumeTriggered?.call();
    }
  }

  /// Stop listening
  void stopListening() {
    _accelSubscription?.cancel();
    _accelSubscription = null;
    _volumeSubscription?.cancel();
    _volumeSubscription = null;
    _isListening = false;
    debugPrint('[Sensor] Stopped listening');
    notifyListeners();
  }

  @override
  void dispose() {
    stopListening();
    super.dispose();
  }
}
