import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../data/category_registry.dart';
import '../../data/transaction_repository.dart';
import '../add_transaction/add_transaction_screen.dart';
import '../reports/reports_screen.dart';
import '../settings/settings_screen.dart';
import '../transaction_history/transaction_history_screen.dart';
import 'models/dashboard_transaction.dart';
import 'widgets/balance_card.dart';
import 'widgets/recent_transaction_tile.dart';
import 'widgets/spending_overview_card.dart';
import 'widgets/stat_card.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _repo = TransactionRepository.instance;

  double _totalIncome = 0;
  double _totalExpense = 0;
  List<DashboardTransaction> _recentTransactions = [];
  List<double> _chartValues = [0, 0, 0, 0, 0, 0, 0];
  List<String> _chartLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final monthEnd = DateTime(now.year, now.month + 1, 0);

    final income = await _repo.getTotalIncome(start: monthStart, end: monthEnd);
    final expense = await _repo.getTotalExpense(start: monthStart, end: monthEnd);

    // Recent transactions (last 5)
    final all = await _repo.getAll();
    final recent = all.take(5).toList();

    final recentTx = recent.map((tx) {
      final cat = CategoryRegistry.get(tx.categoryId);
      final timeAgo = _timeAgo(tx.date);
      return DashboardTransaction(
        title: tx.note.isNotEmpty ? tx.note : cat.label,
        subtitle: '${cat.label} • $timeAgo',
        amountText: tx.isIncome
            ? '+\$${tx.amount.toStringAsFixed(2)}'
            : '-\$${tx.amount.toStringAsFixed(2)}',
        isIncome: tx.isIncome,
        icon: cat.icon,
        iconBg: cat.bg,
        iconColor: cat.fg,
      );
    }).toList();

    // Daily expense chart for last 7 days
    final weekStart = now.subtract(const Duration(days: 6));
    final dailyTotals = await _repo.getDailyTotals(weekStart, now);

    final dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final values = <double>[];
    final labels = <String>[];
    for (var i = 6; i >= 0; i--) {
      final day = DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      final key = DateTime(day.year, day.month, day.day);
      values.add(dailyTotals[key] ?? 0);
      labels.add(dayNames[day.weekday - 1]);
    }

    if (!mounted) return;
    setState(() {
      _totalIncome = income;
      _totalExpense = expense;
      _recentTransactions = recentTx;
      _chartValues = values;
      _chartLabels = labels;
    });
  }

  String _timeAgo(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final txDay = DateTime(date.year, date.month, date.day);
    final diff = today.difference(txDay).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return '${date.month}/${date.day}';
  }

  String _formatCurrency(double amount) {
    if (amount >= 1000) {
      return '\$${amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',')}';
    }
    return '\$${amount.toStringAsFixed(2)}';
  }

  Future<void> _navigateToAddTransaction() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AddTransactionScreen()),
    );
    if (result == true) {
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final balance = _totalIncome - _totalExpense;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Row(
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const SettingsScreen()),
                        );
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [AppColors.primary, AppColors.primary2],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Dashboard',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const ReportsScreen()),
                        );
                      },
                      icon: const Icon(Icons.notifications_none_rounded),
                      color: AppColors.textPrimary,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: BalanceCard(
                  balanceLabel: 'Total Balance',
                  balanceText: _formatCurrency(balance),
                  incomeText: _formatCurrency(_totalIncome),
                  expenseText: _formatCurrency(_totalExpense),
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        iconBg: const Color(0xFFE8F5E9),
                        iconColor: AppColors.success,
                        icon: Icons.arrow_upward_rounded,
                        label: 'Income',
                        value: _formatCurrency(_totalIncome),
                        deltaText: 'This month',
                        valueColor: AppColors.success,
                        deltaColor: AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        iconBg: const Color(0xFFFFEBEE),
                        iconColor: AppColors.error,
                        icon: Icons.arrow_downward_rounded,
                        label: 'Expenses',
                        value: _formatCurrency(_totalExpense),
                        deltaText: 'This month',
                        valueColor: AppColors.error,
                        deltaColor: AppColors.error,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SpendingOverviewCard(
                  values: _chartValues,
                  labels: _chartLabels,
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Recent Transactions',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontSize: 20,
                            ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const TransactionHistoryScreen()),
                        );
                      },
                      child: const Text(
                        'See All',
                        style: TextStyle(color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if (_recentTransactions.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.receipt_long_outlined, size: 48, color: AppColors.textTertiary),
                        const SizedBox(height: 12),
                        Text(
                          'No transactions yet',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tap + to add your first one',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.textTertiary,
                              ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      for (final tx in _recentTransactions) ...[
                        RecentTransactionTile(transaction: tx),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      floatingActionButton: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [AppColors.primary, AppColors.primary2],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x4D6C63FF),
              blurRadius: 16,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: FloatingActionButton(
          onPressed: _navigateToAddTransaction,
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: const Icon(Icons.add, color: Colors.white, size: 28),
        ),
      ),
    );
  }
}
