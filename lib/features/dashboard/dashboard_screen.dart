import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/theme/app_colors.dart';
import '../../data/budget_repository.dart';
import '../../data/category_registry.dart';
import '../../data/transaction_repository.dart';
import '../add_transaction/add_transaction_screen.dart';
import '../sms_import/sms_import_screen.dart';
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
  State<DashboardScreen> createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen> {
  final _repo = TransactionRepository.instance;

  double _totalIncome = 0;
  double _totalExpense = 0;
  List<DashboardTransaction> _recentTransactions = [];
  List<double> _chartValues = [0, 0, 0, 0, 0, 0, 0];
  List<String> _chartLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  List<int?> _recentIds = [];
  double _budgetTotal = 0;
  double _budgetSpent = 0;
  List<_IncomeSource> _incomeSources = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void refresh() => _loadData();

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
            ? '+ETB ${tx.amount.toStringAsFixed(2)}'
            : '-ETB ${tx.amount.toStringAsFixed(2)}',
        isIncome: tx.isIncome,
        icon: cat.icon,
        iconBg: cat.bg,
        iconColor: cat.fg,
      );
    }).toList();

    final recentIds = recent.map((tx) => tx.id).toList();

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

    // Budget
    final budgetRepo = BudgetRepository.instance;
    final monthKey = BudgetRepository.monthKey(now);
    final budget = await budgetRepo.getMonthlyBudget(monthKey);

    // Income sources
    final incomeCatTotals = await _repo.getCategoryTotals(
      type: 'income',
      start: monthStart,
      end: monthEnd,
    );
    final sources = <_IncomeSource>[];
    for (final row in incomeCatTotals) {
      final catId = row['category_id'] as String;
      final total = (row['total'] as num).toDouble();
      final cat = CategoryRegistry.get(catId);
      sources.add(_IncomeSource(
        label: cat.label,
        amount: total,
        icon: cat.icon,
        iconBg: cat.bg,
        iconColor: cat.fg,
      ));
    }

    if (!mounted) return;
    setState(() {
      _totalIncome = income;
      _totalExpense = expense;
      _recentTransactions = recentTx;
      _recentIds = recentIds;
      _chartValues = values;
      _chartLabels = labels;
      _budgetTotal = budget?.amount ?? 0;
      _budgetSpent = expense;
      _incomeSources = sources;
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

  Future<void> _navigateToAddTransaction() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AddTransactionScreen()),
    );
    if (result == true) {
      _loadData();
    }
  }

  Future<void> _navigateToEditTransaction(int index) async {
    final id = _recentIds[index];
    if (id == null) return;

    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AddTransactionScreen(editId: id)),
    );
    if (result == true) {
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppState.of(context);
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
                        alignment: Alignment.center,
                        child: Text(
                          appState.profileInitials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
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
                      onPressed: () async {
                        final result = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(builder: (_) => const SmsImportScreen()),
                        );
                        if (result == true) _loadData();
                      },
                      icon: const Icon(Icons.sms_outlined),
                      tooltip: 'Import from SMS',
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: BalanceCard(
                  balanceLabel: 'Total Balance',
                  balanceText: appState.formatCompact(balance),
                  incomeText: appState.formatCompact(_totalIncome),
                  expenseText: appState.formatCompact(_totalExpense),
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
                        value: appState.formatCompact(_totalIncome),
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
                        value: appState.formatCompact(_totalExpense),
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
              if (_budgetTotal > 0) ...[
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildBudgetCard(appState),
                ),
              ],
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
                      color: Theme.of(context).cardTheme.color,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Theme.of(context).dividerColor),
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
                      for (var i = 0; i < _recentTransactions.length; i++) ...[
                        InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _navigateToEditTransaction(i),
                          child: RecentTransactionTile(transaction: _recentTransactions[i]),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ),
                ),

              // ── Income sources ──
              if (_incomeSources.isNotEmpty) ...[
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Income Sources',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontSize: 20,
                        ),
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      for (final src in _incomeSources) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardTheme.color,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Theme.of(context).dividerColor),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: src.iconBg,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(src.icon, size: 18, color: src.iconColor),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      src.label,
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    if (_totalIncome > 0)
                                      Text(
                                        '${(src.amount / _totalIncome * 100).toStringAsFixed(0)}% of income',
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              color: AppColors.textTertiary,
                                              fontSize: 11,
                                            ),
                                      ),
                                  ],
                                ),
                              ),
                              Text(
                                '+${appState.formatCompact(src.amount)}',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.success,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
              ],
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

  Widget _buildBudgetCard(AppSettings appState) {
    final ratio = _budgetTotal > 0 ? (_budgetSpent / _budgetTotal) : 0.0;
    final remaining = _budgetTotal - _budgetSpent;
    final color = ratio >= 1.0
        ? AppColors.error
        : ratio >= 0.75
            ? const Color(0xFFF9A825)
            : AppColors.success;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.account_balance_wallet_rounded,
                  size: 18, color: color),
              const SizedBox(width: 8),
              Text(
                'Monthly Budget',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
              ),
              const Spacer(),
              Text(
                remaining >= 0
                    ? '${appState.formatCompact(remaining)} left'
                    : '${appState.formatCompact(remaining.abs())} over',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: color,
                      fontSize: 12,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: color.withValues(alpha: 0.15),
              color: color,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${appState.formatCompact(_budgetSpent)} of ${appState.formatCompact(_budgetTotal)} (${(ratio * 100).toStringAsFixed(0)}%)',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textTertiary,
                  fontSize: 11,
                ),
          ),
        ],
      ),
    );
  }
}

class _IncomeSource {
  final String label;
  final double amount;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;

  const _IncomeSource({
    required this.label,
    required this.amount,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
  });
}
