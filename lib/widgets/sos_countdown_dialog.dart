import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_theme.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';

class SosCountdownDialog extends StatefulWidget {
  final VoidCallback onComplete;
  final VoidCallback onCancel;
  final String? userPin;

  const SosCountdownDialog({
    super.key,
    required this.onComplete,
    required this.onCancel,
    this.userPin,
  });

  @override
  State<SosCountdownDialog> createState() => _SosCountdownDialogState();
}

class _SosCountdownDialogState extends State<SosCountdownDialog>
    with SingleTickerProviderStateMixin {
  int _secondsLeft = 10;
  Timer? _timer;
  String _pin = '';
  bool _pinError = false;
  late AnimationController _ringController;

  @override
  void initState() {
    super.initState();
    _ringController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..forward();

    _startCountdown();
  }

  void _startCountdown() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _secondsLeft--;
          if (_secondsLeft <= 0) {
            _timer?.cancel();
            Navigator.of(context).pop();
            widget.onComplete();
          }
        });
      }
    });
  }

  void _onPinDigit(String digit) {
    if (_pin.length >= 4) return;
    setState(() {
      _pin += digit;
      _pinError = false;
    });

    if (_pin.length == 4) {
      _verifyPin();
    }
  }

  void _onPinBackspace() {
    if (_pin.isNotEmpty) {
      setState(() {
        _pin = _pin.substring(0, _pin.length - 1);
        _pinError = false;
      });
    }
  }

  Future<void> _verifyPin() async {
    // Try local pin first
    if (widget.userPin != null && _pin == widget.userPin) {
      _timer?.cancel();
      Navigator.of(context).pop();
      widget.onCancel();
      return;
    }

    // Try fetching from database
    final auth = context.read<AuthService>();
    final db = context.read<DatabaseService>();

    if (auth.uid != null) {
      final user = await db.getUser(auth.uid!);
      if (user != null && user.pin == _pin) {
        _timer?.cancel();
        if (mounted) Navigator.of(context).pop();
        widget.onCancel();
        return;
      }
    }

    setState(() {
      _pin = '';
      _pinError = true;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ringController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppTheme.sosRed.withValues(alpha: 0.3),
            width: 2,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Countdown ring
            SizedBox(
              width: 100,
              height: 100,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AnimatedBuilder(
                    animation: _ringController,
                    builder: (context, child) {
                      return CircularProgressIndicator(
                        value: 1 - _ringController.value,
                        strokeWidth: 6,
                        backgroundColor: AppTheme.sosRed.withValues(alpha: 0.2),
                        valueColor: AlwaysStoppedAnimation(
                          _secondsLeft <= 2
                              ? AppTheme.sosRed
                              : AppTheme.warning,
                        ),
                      );
                    },
                  ),
                  Text(
                    '$_secondsLeft',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: _secondsLeft <= 2
                          ? AppTheme.sosRed
                          : AppTheme.warning,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Sending SOS Alert',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.sosRed,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter your 4-digit PIN to cancel',
              style: TextStyle(
                color: AppTheme.textSecondary.withValues(alpha: 0.8),
              ),
            ),

            const SizedBox(height: 20),

            // PIN display
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (index) {
                final isFilled = index < _pin.length;
                return Container(
                  width: 48,
                  height: 48,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: _pinError
                        ? AppTheme.error.withValues(alpha: 0.1)
                        : AppTheme.cardDarkElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _pinError
                          ? AppTheme.error
                          : isFilled
                          ? AppTheme.primary
                          : AppTheme.textSecondary.withValues(alpha: 0.2),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: isFilled
                        ? Container(
                            width: 12,
                            height: 12,
                            decoration: const BoxDecoration(
                              color: AppTheme.primary,
                              shape: BoxShape.circle,
                            ),
                          )
                        : null,
                  ),
                );
              }),
            ),

            if (_pinError)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Wrong PIN. Try again.',
                  style: TextStyle(color: AppTheme.error, fontSize: 13),
                ),
              ),

            const SizedBox(height: 16),

            // Number keypad
            ..._buildKeypadRows(),

            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildKeypadRows() {
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', '⌫'],
    ];

    return rows.map((row) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: row.map((key) {
            if (key.isEmpty) {
              return const SizedBox(width: 72);
            }
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Material(
                color: AppTheme.cardDarkElevated,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: key == '⌫' ? _onPinBackspace : () => _onPinDigit(key),
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: 56,
                    height: 48,
                    child: Center(
                      child: key == '⌫'
                          ? const Icon(
                              Icons.backspace_outlined,
                              color: AppTheme.textSecondary,
                              size: 20,
                            )
                          : Text(
                              key,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      );
    }).toList();
  }
}
