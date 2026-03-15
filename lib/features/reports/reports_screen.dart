import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../data/category_registry.dart';
import '../../data/transaction_repository.dart';
import 'models/category_report_item.dart';
import 'models/report_period.dart';
import 'widgets/category_report_tile.dart';
import 'widgets/monthly_spending_card.dart';
import 'widgets/period_selector.dart';
import 'widgets/summary_card.dart';

class ReportsScreen extends StatefulWidget {
  final bool showBack;

  const ReportsScreen({super.key, this.showBack = true});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _repo = TransactionRepository.instance;

  ReportPeriod _period = ReportPeriod.month;

  double _totalIncome = 0;
  double _totalExpense = 0;
  List<CategoryReportItem> _categories = [];
  List<double> _weeklyTotals = [0, 0, 0, 0];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final now = DateTime.now();
    DateTime start;
    DateTime end = now;

    switch (_period) {
      case ReportPeriod.week:
        start = now.subtract(Duration(days: now.weekday - 1));
        break;
      case ReportPeriod.month:
        start = DateTime(now.year, now.month, 1);
        break;
      case ReportPeriod.year:
        start = DateTime(now.year, 1, 1);
        break;
    }

    final income = await _repo.getTotalIncome(start: start, end: end);
    final expense = await _repo.getTotalExpense(start: start, end: end);

    final catTotals = await _repo.getCategoryTotals(
      type: 'expense',
      start: start,
      end: end,
    );

    final maxTotal = catTotals.isNotEmpty
        ? (catTotals.first['total'] as num).toDouble()
        : 1.0;

    final categories = catTotals.map((row) {
      final catId = row['category_id'] as String;
      final total = (row['total'] as num).toDouble();
      final count = (row['count'] as int);
      final cat = CategoryRegistry.get(catId);

      return CategoryReportItem(
        title: cat.label,
        subtitle: '$count transaction${count == 1 ? '' : 's'}',
        amountText: '\$${total.toStringAsFixed(2)}',
        progress: (total / maxTotal).clamp(0.0, 1.0),
        icon: cat.icon,
        iconBg: cat.bg,
        accent: cat.fg,
      );
    }).toList();

    final weeklyTotals = await _repo.getWeeklyTotals(now.year, now.month);

    if (!mounted) return;
    setState(() {
      _totalIncome = income;
      _totalExpense = expense;
      _categories = categories;
      _weeklyTotals = weeklyTotals;
      _loading = false;
    });
  }

  String _formatCurrency(double amount) {
    if (amount >= 1000) {
      return '\$${amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',')}';
    }
    return '\$${amount.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (widget.showBack)
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.arrow_back_ios_new_rounded),
                            color: AppColors.textPrimary,
                          )
                        else
                          const SizedBox(width: 48),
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
                      onChanged: (v) {
                        setState(() {
                          _period = v;
                          _loading = true;
                        });
                        _loadData();
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: SummaryCard(
                            label: 'Total Income',
                            amount: _formatCurrency(_totalIncome),
                            delta: _period == ReportPeriod.month
                                ? 'This month'
                                : _period == ReportPeriod.week
                                    ? 'This week'
                                    : 'This year',
                            isIncome: true,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SummaryCard(
                            label: 'Total Expense',
                            amount: _formatCurrency(_totalExpense),
                            delta: _period == ReportPeriod.month
                                ? 'This month'
                                : _period == ReportPeriod.week
                                    ? 'This week'
                                    : 'This year',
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
                    MonthlySpendingCard(weeklyTotals: _weeklyTotals),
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
                    if (_categories.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 20),
                          child: Text(
                            'No expense data yet',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                          ),
                        ),
                      )
                    else
                      for (final item in _categories) ...[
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
