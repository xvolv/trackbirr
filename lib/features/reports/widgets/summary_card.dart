import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';

class SummaryCard extends StatelessWidget {
  final String label;
  final String amount;
  final String delta;
  final bool isIncome;

  const SummaryCard({
    super.key,
    required this.label,
    required this.amount,
    required this.delta,
    required this.isIncome,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isIncome ? const Color(0xFFE8F5E9) : const Color(0xFFFFE5E5);
    final accent = isIncome ? AppColors.success : AppColors.error;
    final icon = isIncome ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: accent),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: accent.withValues(alpha: 0.7),
                ),
          ),
          const SizedBox(height: 6),
          Text(
            amount,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            delta,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
          ),
        ],
      ),
    );
  }
}
