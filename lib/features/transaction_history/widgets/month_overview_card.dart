import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';

class MonthOverviewCard extends StatelessWidget {
  final String monthLabel;
  final String balanceText;
  final String incomeText;
  final String expenseText;

  const MonthOverviewCard({
    super.key,
    required this.monthLabel,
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
            monthLabel,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
          ),
          const SizedBox(height: 10),
          Text(
            balanceText,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 40,
                ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.arrow_upward_rounded, size: 16, color: AppColors.primary2),
                    const SizedBox(width: 6),
                    Text(
                      'Income\n$incomeText',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            height: 1.2,
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 28, color: Colors.white.withValues(alpha: 0.3)),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Icon(Icons.arrow_downward_rounded, size: 16, color: Color(0xFFFF6B9D)),
                    const SizedBox(width: 6),
                    Text(
                      'Expense\n$expenseText',
                      textAlign: TextAlign.right,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            height: 1.2,
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
