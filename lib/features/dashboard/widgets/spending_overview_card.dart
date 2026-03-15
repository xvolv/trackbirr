import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import 'spending_overview_chart.dart';

class SpendingOverviewCard extends StatelessWidget {
  final List<double> values;
  final List<String> labels;

  const SpendingOverviewCard({
    super.key,
    required this.values,
    required this.labels,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 12,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Spending Overview',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            width: double.infinity,
            child: SpendingOverviewChart(values: values, labels: labels),
          ),
        ],
      ),
    );
  }
}
