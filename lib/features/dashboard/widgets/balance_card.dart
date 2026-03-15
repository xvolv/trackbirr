import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';

class BalanceCard extends StatelessWidget {
  final String balanceLabel;
  final String balanceText;
  final String incomeText;
  final String expenseText;

  const BalanceCard({
    super.key,
    required this.balanceLabel,
    required this.balanceText,
    required this.incomeText,
    required this.expenseText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [AppColors.primary, Color(0xFF5B54E8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            balanceLabel,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
          ),
          const SizedBox(height: 12),
          Text(
            balanceText,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 42,
                ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.arrow_upward_rounded, size: 16, color: AppColors.primary2),
              const SizedBox(width: 6),
              Text(
                incomeText,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(width: 16),
              Container(width: 1, height: 16, color: Colors.white.withValues(alpha: 0.25)),
              const SizedBox(width: 16),
              const Icon(Icons.arrow_downward_rounded, size: 16, color: Color(0xFFFF6B9D)),
              const SizedBox(width: 6),
              Text(
                expenseText,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
