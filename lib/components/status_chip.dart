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
    final dark = Theme.of(context).brightness == Brightness.dark;
    // (background, text) for each tone.
    final colors = switch ((tone, dark)) {
      (StatusTone.good, false) => const (Color(0xFFD7F3E8), Color(0xFF116B4E)),
      (StatusTone.warn, false) => const (Color(0xFFFFE8B8), Color(0xFF8F5D00)),
      (StatusTone.bad, false) => const (Color(0xFFF8D7DA), Color(0xFF8E1D24)),
      (StatusTone.neutral, false) => const (
          Color(0xFFDCE6F9),
          Color(0xFF34507E)
        ),
      (StatusTone.good, true) => const (Color(0xFF12382B), Color(0xFF7FE0B8)),
      (StatusTone.warn, true) => const (Color(0xFF3A2C0B), Color(0xFFFFD27A)),
      (StatusTone.bad, true) => const (Color(0xFF3F1A1E), Color(0xFFFFA3AB)),
      (StatusTone.neutral, true) => const (
          Color(0xFF1C2A45),
          Color(0xFFA9C1EE)
        ),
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
