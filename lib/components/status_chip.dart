import 'package:flutter/material.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.tone,
  });

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = switch (tone) {
      StatusTone.good => const (Color(0xFFD7F3E8), Color(0xFF116B4E)),
      StatusTone.warn => const (Color(0xFFFFE8B8), Color(0xFF8F5D00)),
      StatusTone.bad => const (Color(0xFFF8D7DA), Color(0xFF8E1D24)),
      StatusTone.neutral => const (Color(0xFFDCE6F9), Color(0xFF34507E)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.$1,
        border: Border.all(
          color: colors.$2.withValues(alpha: 0.18),
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: colors.$2,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

enum StatusTone { good, warn, bad, neutral }
