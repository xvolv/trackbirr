import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/theme/app_colors.dart';
import '../../data/budget_repository.dart';
import '../../data/category_registry.dart';
import '../../data/transaction_repository.dart';

class BudgetScreen extends StatefulWidget {
  final bool showBack;

  const BudgetScreen({super.key, this.showBack = true});

  @override
  State<BudgetScreen> createState() => BudgetScreenState();
}

class BudgetScreenState extends State<BudgetScreen> {
  final _budgetRepo = BudgetRepository.instance;
  final _txRepo = TransactionRepository.instance;

  bool _loading = true;
  double _totalBudget = 0;
  double _totalSpent = 0;
  double _totalIncome = 0;
  List<_CategoryBudgetItem> _items = [];
  int _daysLeft = 0;

  final String _currentMonth = BudgetRepository.monthKey(DateTime.now());
  final String _monthLabel = _buildMonthLabel(DateTime.now());

  static String _buildMonthLabel(DateTime now) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[now.month - 1]} ${now.year}';
  }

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
    final daysInMonth = monthEnd.day;
    final daysLeft = daysInMonth - now.day + 1;

    final budget = await _budgetRepo.getMonthlyBudget(_currentMonth);
    final totalSpent = await _txRepo.getTotalExpense(
      start: monthStart, end: monthEnd,
    );
    final totalIncome = await _txRepo.getTotalIncome(
      start: monthStart, end: monthEnd,
    );

    final catBudgets = await _budgetRepo.getCategoryBudgets(_currentMonth);
    final catTotals = await _txRepo.getCategoryTotals(
      type: 'expense', start: monthStart, end: monthEnd,
    );

    final spendingMap = <String, double>{};
    for (final row in catTotals) {
      spendingMap[row['category_id'] as String] =
          (row['total'] as num).toDouble();
    }

    final items = <_CategoryBudgetItem>[];
    for (final cb in catBudgets) {
      final cat = CategoryRegistry.get(cb.categoryId ?? 'other');
      final spent = spendingMap[cb.categoryId] ?? 0;
      items.add(_CategoryBudgetItem(
        categoryId: cb.categoryId ?? 'other',
        label: cat.label,
        icon: cat.icon,
        iconBg: cat.bg,
        iconColor: cat.fg,
        budgetAmount: cb.amount,
        spentAmount: spent,
      ));
    }

    for (final entry in spendingMap.entries) {
      if (!items.any((i) => i.categoryId == entry.key)) {
        final cat = CategoryRegistry.get(entry.key);
        items.add(_CategoryBudgetItem(
          categoryId: entry.key,
          label: cat.label,
          icon: cat.icon,
          iconBg: cat.bg,
          iconColor: cat.fg,
          budgetAmount: 0,
          spentAmount: entry.value,
        ));
      }
    }

    items.sort((a, b) => b.spentAmount.compareTo(a.spentAmount));

    if (!mounted) return;
    setState(() {
      _totalBudget = budget?.amount ?? 0;
      _totalSpent = totalSpent;
      _totalIncome = totalIncome;
      _items = items;
      _daysLeft = daysLeft;
      _loading = false;
    });
  }

  Future<void> _setTotalBudget() async {
    final controller = TextEditingController(
      text: _totalBudget > 0 ? _totalBudget.toStringAsFixed(0) : '',
    );
    final result = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          24, 24, 24,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _totalBudget > 0 ? 'Edit Monthly Budget' : 'Set Your Monthly Budget',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'How much do you plan to spend this month? This helps you track your spending and stay on target.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
              decoration: InputDecoration(
                prefixText: 'ETB  ',
                prefixStyle: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textTertiary,
                ),
                hintText: '0',
                hintStyle: TextStyle(color: AppColors.textTertiary),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.primary, width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20, vertical: 18,
                ),
              ),
            ),
            const SizedBox(height: 20),
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                final val = double.tryParse(controller.text);
                if (val != null && val > 0) Navigator.pop(context, val);
              },
              child: Container(
                width: double.infinity,
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primary2],
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x4D6C63FF),
                      blurRadius: 16,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const Text(
                  'Save Budget',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (result != null) {
      await _budgetRepo.setBudget(
        month: _currentMonth,
        categoryId: null,
        amount: result,
      );
      _loadData();
    }
  }

  Future<void> _setCategoryBudget(String categoryId, String label) async {
    final existing = _items
        .where((i) => i.categoryId == categoryId)
        .map((i) => i.budgetAmount)
        .firstOrNull;

    final controller = TextEditingController(
      text: existing != null && existing > 0 ? existing.toStringAsFixed(0) : '',
    );

    final result = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          24, 24, 24,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Budget for $label',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Set a spending limit for $label this month.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
              decoration: InputDecoration(
                prefixText: 'ETB  ',
                prefixStyle: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textTertiary,
                ),
                hintText: '0',
                hintStyle: TextStyle(color: AppColors.textTertiary),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.primary, width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20, vertical: 18,
                ),
              ),
            ),
            const SizedBox(height: 20),
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                final val = double.tryParse(controller.text);
                if (val != null && val > 0) Navigator.pop(context, val);
              },
              child: Container(
                width: double.infinity,
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primary2],
                  ),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'Save',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (result != null) {
      await _budgetRepo.setBudget(
        month: _currentMonth,
        categoryId: categoryId,
        amount: result,
      );
      _loadData();
    }
  }

  Color _progressColor(double ratio) {
    if (ratio >= 1.0) return AppColors.error;
    if (ratio >= 0.75) return const Color(0xFFF9A825);
    return AppColors.success;
  }

  String _progressEmoji(double ratio) {
    if (ratio >= 1.0) return '🔴';
    if (ratio >= 0.75) return '🟡';
    return '🟢';
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppState.of(context);
    final ratio = _totalBudget > 0 ? (_totalSpent / _totalBudget) : 0.0;
    final remaining = _totalBudget - _totalSpent;
    final dailyAllowance =
        _totalBudget > 0 && _daysLeft > 0 && remaining > 0
            ? remaining / _daysLeft
            : 0.0;

    return Scaffold(
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      children: [
                        if (widget.showBack)
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.arrow_back_ios_new_rounded),
                          )
                        else
                          const SizedBox(width: 48),
                        Expanded(
                          child: Text(
                            'Budget',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),

                    // Month label
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            _monthLabel,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── No budget set: guided empty state ──
                    if (_totalBudget == 0) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, Color(0xFF5B54E8)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x336C63FF),
                              blurRadius: 20,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.savings_outlined,
                                size: 56, color: Colors.white70),
                            const SizedBox(height: 16),
                            Text(
                              'Take Control of Your Money',
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 20,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Set a monthly spending limit to track where your money goes and avoid overspending.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: Colors.white70,
                                    height: 1.5,
                                  ),
                            ),
                            const SizedBox(height: 24),
                            InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: _setTotalBudget,
                              child: Container(
                                width: double.infinity,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_rounded,
                                        color: AppColors.primary, size: 22),
                                    SizedBox(width: 8),
                                    Text(
                                      'Set Monthly Budget',
                                      style: TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Show this month's spending summary even without budget
                      if (_totalSpent > 0 || _totalIncome > 0) ...[
                        const SizedBox(height: 20),
                        Text(
                          "This Month's Activity",
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _summaryTile(
                                Icons.arrow_upward_rounded,
                                'Income',
                                appState.formatCompact(_totalIncome),
                                AppColors.success,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _summaryTile(
                                Icons.arrow_downward_rounded,
                                'Spent',
                                appState.formatCompact(_totalSpent),
                                AppColors.error,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],

                    // ── Budget is set: full dashboard ──
                    if (_totalBudget > 0) ...[
                      // Hero card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, Color(0xFF5B54E8)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x336C63FF),
                              blurRadius: 20,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Monthly Budget',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: Colors.white70,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                                InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: _setTotalBudget,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white24,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.edit_rounded,
                                            size: 14, color: Colors.white),
                                        SizedBox(width: 4),
                                        Text(
                                          'Edit',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              appState.formatCompact(_totalBudget),
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                  ),
                            ),
                            const SizedBox(height: 18),

                            // Progress bar
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: ratio.clamp(0.0, 1.0),
                                minHeight: 12,
                                backgroundColor: Colors.white24,
                                color: ratio >= 1.0
                                    ? const Color(0xFFFF6B6B)
                                    : ratio >= 0.75
                                        ? const Color(0xFFFFD93D)
                                        : const Color(0xFF6BCB77),
                              ),
                            ),
                            const SizedBox(height: 6),

                            // Status message
                            Text(
                              remaining >= 0
                                  ? '${_progressEmoji(ratio)} ${appState.formatCompact(remaining)} remaining'
                                  : '${_progressEmoji(ratio)} ${appState.formatCompact(remaining.abs())} over budget!',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Stats row
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _heroStat(
                                        'Spent',
                                        appState.formatCompact(_totalSpent),
                                        Icons.arrow_downward_rounded),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 32,
                                    color: Colors.white24,
                                  ),
                                  Expanded(
                                    child: _heroStat(
                                        'Used',
                                        '${(ratio * 100).toStringAsFixed(0)}%',
                                        Icons.pie_chart_rounded),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 32,
                                    color: Colors.white24,
                                  ),
                                  Expanded(
                                    child: _heroStat(
                                        '$_daysLeft days left',
                                        dailyAllowance > 0
                                            ? '${appState.formatCompact(dailyAllowance)}/day'
                                            : '-',
                                        Icons.calendar_today_rounded),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Quick stats row (income vs spent)
                      Row(
                        children: [
                          Expanded(
                            child: _summaryTile(
                              Icons.arrow_upward_rounded,
                              'Income',
                              appState.formatCompact(_totalIncome),
                              AppColors.success,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _summaryTile(
                              Icons.arrow_downward_rounded,
                              'Spent',
                              appState.formatCompact(_totalSpent),
                              AppColors.error,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Category heading
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Spending by Category',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ),
                          Text(
                            'Tap to set limit',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: AppColors.textTertiary,
                                  fontSize: 11,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      if (_items.isEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 32),
                            child: Column(
                              children: [
                                Icon(Icons.category_outlined,
                                    size: 48, color: AppColors.textTertiary),
                                const SizedBox(height: 12),
                                Text(
                                  'No spending this month yet',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Categories will appear as you add transactions',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: AppColors.textTertiary,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        for (final item in _items) ...[
                          _categoryTile(item, appState),
                          const SizedBox(height: 10),
                        ],
                    ],
                  ],
                ),
              ),
      ),
    );
  }

  // ─── Widget Helpers ──────────────────────────────────────

  Widget _heroStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 16, color: Colors.white60),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _summaryTile(
      IconData icon, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textTertiary,
                      fontSize: 11,
                    ),
              ),
              Text(
                value,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: color,
                      fontSize: 15,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _categoryTile(_CategoryBudgetItem item, AppSettings appState) {
    final hasBudget = item.budgetAmount > 0;
    final ratio = hasBudget ? (item.spentAmount / item.budgetAmount) : 0.0;
    final color = hasBudget ? _progressColor(ratio) : AppColors.textTertiary;
    final remaining = hasBudget ? item.budgetAmount - item.spentAmount : 0.0;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _setCategoryBudget(item.categoryId, item.label),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: item.iconBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(item.icon, size: 20, color: item.iconColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.label,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hasBudget
                            ? remaining >= 0
                                ? '${appState.formatCompact(remaining)} left of ${appState.formatCompact(item.budgetAmount)}'
                                : '${appState.formatCompact(remaining.abs())} over ${appState.formatCompact(item.budgetAmount)} limit'
                            : '${appState.formatCompact(item.spentAmount)} spent — tap to set limit',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(
                              color: hasBudget ? color : AppColors.textTertiary,
                              fontSize: 12,
                              fontWeight: hasBudget ? FontWeight.w600 : FontWeight.w500,
                            ),
                      ),
                    ],
                  ),
                ),
                if (hasBudget)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${(ratio * 100).toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: color,
                        fontSize: 13,
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ),
              ],
            ),
            if (hasBudget) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: ratio.clamp(0.0, 1.0),
                  minHeight: 6,
                  backgroundColor: color.withValues(alpha: 0.12),
                  color: color,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CategoryBudgetItem {
  final String categoryId;
  final String label;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final double budgetAmount;
  final double spentAmount;

  const _CategoryBudgetItem({
    required this.categoryId,
    required this.label,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.budgetAmount,
    required this.spentAmount,
  });
}
