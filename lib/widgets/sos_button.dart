import 'package:flutter/material.dart';
import '../config/app_theme.dart';

class SosButton extends StatefulWidget {
  final VoidCallback onPressed;
  final double size;

  const SosButton({super.key, required this.onPressed, this.size = 140});

  @override
  State<SosButton> createState() => _SosButtonState();
}

class _SosButtonState extends State<SosButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final pulseValue = _pulseController.value;
        return Stack(
          alignment: Alignment.center,
          children: [
            // Outer pulse ring 3
            Container(
              width: widget.size + 60 + (pulseValue * 20),
              height: widget.size + 60 + (pulseValue * 20),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.sosRed.withValues(
                  alpha: 0.05 * (1 - pulseValue),
                ),
              ),
            ),
            // Outer pulse ring 2
            Container(
              width: widget.size + 40 + (pulseValue * 12),
              height: widget.size + 40 + (pulseValue * 12),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.sosRed.withValues(
                  alpha: 0.08 * (1 - pulseValue),
                ),
              ),
            ),
            // Outer pulse ring 1
            Container(
              width: widget.size + 20 + (pulseValue * 8),
              height: widget.size + 20 + (pulseValue * 8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.sosRed.withValues(
                  alpha: 0.12 * (1 - pulseValue),
                ),
              ),
            ),
            // Main button
            GestureDetector(
              onTap: widget.onPressed,
              child: Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppTheme.sosGradient,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.sosRed.withValues(
                        alpha: 0.4 + pulseValue * 0.2,
                      ),
                      blurRadius: 20 + pulseValue * 10,
                      spreadRadius: 2 + pulseValue * 3,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.emergency_rounded,
                      size: widget.size * 0.3,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'SOS',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: widget.size * 0.16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
