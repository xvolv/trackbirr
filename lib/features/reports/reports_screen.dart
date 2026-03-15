import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'models/category_report_item.dart';
import 'models/report_period.dart';
import 'widgets/category_report_tile.dart';
import 'widgets/monthly_spending_card.dart';
import 'widgets/period_selector.dart';
import 'widgets/summary_card.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  ReportPeriod _period = ReportPeriod.month;

  @override
  Widget build(BuildContext context) {
    final categories = <CategoryReportItem>[
      const CategoryReportItem(
        title: 'Food & Drink',
        subtitle: '45 transactions',
        amountText: '\$624.50',
        progress: 0.7,
        icon: Icons.coffee_outlined,
        iconBg: Color(0xFFE5F4FF),
        accent: Color(0xFF1976D2),
      ),
      const CategoryReportItem(
        title: 'Shopping',
        subtitle: '28 transactions',
        amountText: '\$389.20',
        progress: 0.58,
        icon: Icons.shopping_cart_outlined,
        iconBg: Color(0xFFFFE5E5),
        accent: AppColors.error,
      ),
      const CategoryReportItem(
        title: 'Transportation',
        subtitle: '32 transactions',
        amountText: '\$245.80',
        progress: 0.35,
        icon: Icons.local_gas_station_outlined,
        iconBg: Color(0xFFFFF4E5),
        accent: Color(0xFFF57C00),
      ),
      const CategoryReportItem(
        title: 'Entertainment',
        subtitle: '15 transactions',
        amountText: '\$178.50',
        progress: 0.28,
        icon: Icons.music_note_outlined,
        iconBg: Color(0xFFFFF9C4),
        accent: Color(0xFFF57F17),
      ),
      const CategoryReportItem(
        title: 'Bills',
        subtitle: '8 transactions',
        amountText: '\$156.00',
        progress: 0.22,
        icon: Icons.receipt_long_outlined,
        iconBg: Color(0xFFF3E5F5),
        accent: Color(0xFF7B1FA2),
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded),
                    color: AppColors.textPrimary,
                  ),
                  Expanded(
                    child: Text(
                      'Reports',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.file_download_outlined),
                    color: AppColors.textPrimary,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              PeriodSelector(
                value: _period,
                onChanged: (v) => setState(() => _period = v),
              ),
              const SizedBox(height: 14),
              const Row(
                children: [
                  Expanded(
                    child: SummaryCard(
                      label: 'Total Income',
                      amount: '\$4,230.00',
                      delta: '+12.5% vs last month',
                      isIncome: true,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: SummaryCard(
                      label: 'Total Expense',
                      amount: '\$1,847.00',
                      delta: '-8.3% vs last month',
                      isIncome: false,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                'Monthly Spending',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 12),
              const MonthlySpendingCard(),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Top Categories',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {},
                    child: const Text(
                      'View All',
                      style: TextStyle(color: AppColors.primary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final item in categories) ...[
                CategoryReportTile(item: item),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }
}
