import 'package:flutter/material.dart';

class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (bg, fg) = _pair(status, scheme);
    return Chip(
      label: Text(
        status,
        style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 12, letterSpacing: 0.2),
      ),
      backgroundColor: bg,
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 4),
    );
  }
}

(Color, Color) _pair(String s, ColorScheme scheme) {
  switch (s) {
    case 'placed':
      return (scheme.primaryContainer, scheme.onPrimaryContainer);
    case 'confirmed':
      return (scheme.tertiaryContainer, scheme.onTertiaryContainer);
    case 'awaiting_drivers':
      return (scheme.errorContainer.withValues(alpha: 0.65), scheme.onErrorContainer);
    case 'driver_offered':
      return (scheme.secondaryContainer, scheme.onSecondaryContainer);
    case 'assigned':
      return (scheme.primary.withValues(alpha: 0.15), scheme.primary);
    case 'picked_up':
      return (const Color(0xFFE8F5E9), const Color(0xFF1B5E20));
    case 'delivered':
      return (scheme.surfaceContainerHighest, scheme.onSurfaceVariant);
    default:
      return (scheme.surfaceContainerHigh, scheme.onSurfaceVariant);
  }
}
