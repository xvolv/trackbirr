import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/theme/app_colors.dart';
import '../../data/category_registry.dart';
import '../../data/income_plan_repository.dart';
import '../../data/transaction_repository.dart';

class IncomePlanScreen extends StatefulWidget {
  final bool showBack;

  const IncomePlanScreen({super.key, this.showBack = true});

  @override
  State<IncomePlanScreen> createState() => IncomePlanScreenState();
}

class IncomePlanScreenState extends State<IncomePlanScreen> {
  final _planRepo = IncomePlanRepository.instance;
  final _txRepo = TransactionRepository.instance;

  bool _loading = true;
  double _totalExpected = 0;
  double _totalActual = 0;
  List<_SourceItem> _sources = [];

  final String _currentMonth = IncomePlanRepository.monthKey(DateTime.now());

  String get _monthLabel {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final now = DateTime.now();
    return '${months[now.month - 1]} ${now.year}';
  }

  void refresh() => _loadData();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final monthEnd = DateTime(now.year, now.month + 1, 0);

    final plans = await _planRepo.getPlans(_currentMonth);
    final totalExpected = await _planRepo.getTotalExpected(_currentMonth);
    final totalActual = await _txRepo.getTotalIncome(
      start: monthStart, end: monthEnd,
    );

    // Get actual income by category
    final catTotals = await _txRepo.getCategoryTotals(
      type: 'income', start: monthStart, end: monthEnd,
    );
    final actualMap = <String, double>{};
    for (final row in catTotals) {
      actualMap[row['category_id'] as String] =
          (row['total'] as num).toDouble();
    }

    final items = <_SourceItem>[];

    // Planned sources
    for (final plan in plans) {
      final cat = CategoryRegistry.get(plan.categoryId);
      final actual = actualMap.remove(plan.categoryId) ?? 0;
      items.add(_SourceItem(
        categoryId: plan.categoryId,
        label: cat.label,
        icon: cat.icon,
        iconBg: cat.bg,
        iconColor: cat.fg,
        expected: plan.expectedAmount,
        actual: actual,
        note: plan.note,
        planId: plan.id,
      ));
    }

    // Unplanned income sources (actual income with no plan)
    for (final entry in actualMap.entries) {
      final cat = CategoryRegistry.get(entry.key);
      items.add(_SourceItem(
        categoryId: entry.key,
        label: cat.label,
        icon: cat.icon,
        iconBg: cat.bg,
        iconColor: cat.fg,
        expected: 0,
        actual: entry.value,
        note: '',
        planId: null,
      ));
    }

    if (!mounted) return;
    setState(() {
      _totalExpected = totalExpected;
      _totalActual = totalActual;
      _sources = items;
      _loading = false;
    });
  }

  Future<void> _addOrEditPlan({String? categoryId, double? currentAmount, String? currentNote}) async {
    // Category picker
    String? selectedCatId = categoryId;
    final amountController = TextEditingController(
      text: currentAmount != null && currentAmount > 0
          ? currentAmount.toStringAsFixed(0)
          : '',
    );
    final noteController = TextEditingController(text: currentNote ?? '');

    final incomeCats = CategoryRegistry.incomeCategories;

    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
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
                categoryId != null ? 'Edit Income Source' : 'Add Income Source',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'Set how much you expect to earn from this source each month.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
              ),
              const SizedBox(height: 18),

              // Category selector
              if (categoryId == null) ...[
                Text(
                  'Source',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 44,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: incomeCats.length,
                    itemBuilder: (context, i) {
                      final cat = incomeCats[i];
                      final selected = selectedCatId == cat.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () =>
                              setSheetState(() => selectedCatId = cat.id),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: selected ? cat.bg : null,
                              borderRadius: BorderRadius.circular(12),
                              border: selected
                                  ? Border.all(color: cat.fg, width: 2)
                                  : Border.all(
                                      color: Theme.of(context).dividerColor),
                            ),
                            child: Row(
                              children: [
                                Icon(cat.icon, size: 18, color: cat.fg),
                                const SizedBox(width: 6),
                                Text(
                                  cat.label,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: selected
                                        ? cat.fg
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Amount
              Text(
                'Expected Monthly Amount',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                autofocus: categoryId != null,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
                decoration: InputDecoration(
                  prefixText: 'ETB  ',
                  prefixStyle: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textTertiary,
                  ),
                  hintText: '0',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        const BorderSide(color: AppColors.primary, width: 2),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18, vertical: 14,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Note
              TextField(
                controller: noteController,
                decoration: InputDecoration(
                  hintText: 'Add a note (optional)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18, vertical: 14,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Save button
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  final val = double.tryParse(amountController.text);
                  if (val != null && val > 0 && selectedCatId != null) {
                    Navigator.pop(context, {
                      'categoryId': selectedCatId,
                      'amount': val,
                      'note': noteController.text.trim(),
                    });
                  }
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
                    'Save Income Plan',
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
      ),
    );

    if (result != null) {
      await _planRepo.setPlan(
        month: _currentMonth,
        categoryId: result['categoryId'] as String,
        expectedAmount: result['amount'] as double,
        note: result['note'] as String,
      );
      _loadData();
    }
  }

  Future<void> _deletePlan(int? planId) async {
    if (planId == null) return;
    await _planRepo.delete(planId);
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppState.of(context);
    final ratio = _totalExpected > 0
        ? (_totalActual / _totalExpected)
        : 0.0;

    return Scaffold(
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                    child: Row(
                      children: [
                        if (widget.showBack)
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.arrow_back_ios_new_rounded),
                          )
                        else
                          const SizedBox(width: 48),
                        Expanded(
                          child: Text(
                            'Income Plan',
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
                        IconButton(
                          onPressed: () => _addOrEditPlan(),
                          icon: const Icon(Icons.add_rounded,
                              color: AppColors.primary),
                        ),
                      ],
                    ),
                  ),

                  // Month badge
                  Container(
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
                  const SizedBox(height: 14),

                  // Hero summary
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: const LinearGradient(
                          colors: [Color(0xFF2E7D32), Color(0xFF43A047)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x332E7D32),
                            blurRadius: 20,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Expected Income',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _totalExpected > 0
                                          ? appState.formatCompact(_totalExpected)
                                          : 'Not planned',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 24,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 1, height: 40,
                                color: Colors.white30,
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Text(
                                      'Actual Received',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      appState.formatCompact(_totalActual),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 24,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (_totalExpected > 0) ...[
                            const SizedBox(height: 14),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: ratio.clamp(0.0, 1.0),
                                minHeight: 10,
                                backgroundColor: Colors.white24,
                                color: ratio >= 1.0
                                    ? const Color(0xFF6BCB77)
                                    : Colors.white,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              ratio >= 1.0
                                  ? '✅ You\'ve reached your income goal!'
                                  : '${(ratio * 100).toStringAsFixed(0)}% of expected income received',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Section header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Income Sources',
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
                          '${_sources.length} source${_sources.length == 1 ? '' : 's'}',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                color: AppColors.textTertiary,
                                fontSize: 12,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Sources list
                  Expanded(
                    child: _sources.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.account_balance_wallet_outlined,
                                    size: 56, color: AppColors.textTertiary),
                                const SizedBox(height: 14),
                                Text(
                                  'No income sources yet',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textSecondary,
                                      ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Tap + to plan your income sources\nfor this month',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: AppColors.textTertiary,
                                        height: 1.4,
                                      ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                            itemCount: _sources.length,
                            itemBuilder: (context, index) {
                              final src = _sources[index];
                              return _buildSourceTile(src, appState);
                            },
                          ),
                  ),
                ],
              ),
      ),
      floatingActionButton: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [AppColors.primary, AppColors.primary2],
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
          onPressed: () => _addOrEditPlan(),
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: const Icon(Icons.add, color: Colors.white, size: 28),
        ),
      ),
    );
  }

  Widget _buildSourceTile(_SourceItem src, AppSettings appState) {
    final hasExpected = src.expected > 0;
    final ratio = hasExpected ? (src.actual / src.expected) : 0.0;
    final isGoalMet = ratio >= 1.0;
    final statusColor = isGoalMet
        ? AppColors.success
        : hasExpected
            ? AppColors.primary
            : AppColors.textTertiary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _addOrEditPlan(
          categoryId: src.categoryId,
          currentAmount: src.expected,
          currentNote: src.note,
        ),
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
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: src.iconBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(src.icon, size: 20, color: src.iconColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                src.label,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            if (isGoalMet)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.success.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  '✅ Received',
                                  style: TextStyle(
                                    color: AppColors.success,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          hasExpected
                              ? '${appState.formatCompact(src.actual)} of ${appState.formatCompact(src.expected)} expected'
                              : '${appState.formatCompact(src.actual)} received (no plan set)',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                color: AppColors.textTertiary,
                                fontSize: 12,
                              ),
                        ),
                        if (src.note.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              src.note,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppColors.textTertiary,
                                    fontSize: 11,
                                    fontStyle: FontStyle.italic,
                                  ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '+${appState.formatCompact(src.actual)}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: statusColor,
                          fontSize: 14,
                        ),
                      ),
                      if (src.planId != null)
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => _deletePlan(src.planId),
                          child: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: AppColors.error.withValues(alpha: 0.6),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              if (hasExpected) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: ratio.clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: statusColor.withValues(alpha: 0.12),
                    color: statusColor,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SourceItem {
  final String categoryId;
  final String label;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final double expected;
  final double actual;
  final String note;
  final int? planId;

  const _SourceItem({
    required this.categoryId,
    required this.label,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.expected,
    required this.actual,
    required this.note,
    required this.planId,
  });
}
