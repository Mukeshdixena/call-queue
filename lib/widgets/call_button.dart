import 'package:flutter/material.dart';

class CallButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isCalling;
  final String phoneNumber;

  const CallButton({
    super.key,
    required this.onPressed,
    this.isCalling = false,
    required this.phoneNumber,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      width: double.infinity,
      height: 64,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF10B981), // Vibrant Emerald Green for primary action
          foregroundColor: Colors.white,
          elevation: 2,
          shadowColor: const Color(0xFF10B981).withValues(alpha: 0.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.phone_enabled_rounded,
                size: 26,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 14),
            Text(
              isCalling ? 'DIALING...' : 'CALL NOW',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
