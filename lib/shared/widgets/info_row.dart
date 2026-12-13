import 'package:flutter/material.dart';

class InfoRow extends StatelessWidget {
  const InfoRow(this.icon, this.label, this.value, {super.key, this.extra});

  final IconData icon;
  final String label;
  final String value;
  final Widget? extra; // e.g. a link button under the value

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: muted),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: text.labelMedium?.copyWith(color: muted)),
              const SizedBox(height: 2),
              Text(value, style: text.bodyLarge),
              if (extra != null) extra!,
            ],
          ),
        ),
      ],
    );
  }
}
