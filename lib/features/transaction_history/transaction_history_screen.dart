import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/theme/app_colors.dart';
import '../../data/category_registry.dart';
import '../../data/transaction_repository.dart';
import '../add_transaction/add_transaction_screen.dart';
import 'models/history_filter.dart';
import 'models/history_transaction.dart';
import 'widgets/filter_tabs.dart';
import 'widgets/history_transaction_tile.dart';
import 'widgets/month_overview_card.dart';

class TransactionHistoryScreen extends StatefulWidget {
  final bool showBack;

  const TransactionHistoryScreen({super.key, this.showBack = true});

  @override
  State<TransactionHistoryScreen> createState() => TransactionHistoryScreenState();
}

class TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  final _repo = TransactionRepository.instance;

  HistoryFilter _filter = HistoryFilter.all;

  double _monthIncome = 0;
  double _monthExpense = 0;

  final Map<String, List<HistoryTransaction>> _groups = {};
  final List<String> _groupOrder = [];
  bool _loading = true;

  // Date range filter
  DateTime? _filterStart;
  DateTime? _filterEnd;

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

    final all = _filterStart != null && _filterEnd != null
        ? await _repo.getByDateRange(_filterStart!, _filterEnd!)
        : await _repo.getAll();

    final groups = <String, List<HistoryTransaction>>{};
    final groupOrder = <String>[];

    for (final tx in all) {
      final label = _dateLabel(tx.date);
      final cat = CategoryRegistry.get(tx.categoryId);

      final htx = HistoryTransaction(
        id: tx.id,
        title: tx.note.isNotEmpty ? tx.note : cat.label,
        subtitle: '${cat.label} • ${_timeOfDay(tx.date)}',
        amountText: tx.isIncome
            ? '+\$${tx.amount.toStringAsFixed(2)}'
            : '-\$${tx.amount.toStringAsFixed(2)}',
        isIncome: tx.isIncome,
        icon: cat.icon,
        iconBg: cat.bg,
        iconColor: cat.fg,
      );

      if (!groups.containsKey(label)) {
        groups[label] = [];
        groupOrder.add(label);
      }
      groups[label]!.add(htx);
    }

    if (!mounted) return;
    setState(() {
      _monthIncome = income;
      _monthExpense = expense;
      _groups
        ..clear()
        ..addAll(groups);
      _groupOrder
        ..clear()
        ..addAll(groupOrder);
      _loading = false;
    });
  }

  Future<void> _deleteTransaction(int? id) async {
    if (id == null) return;
    await _repo.delete(id);
    _loadData();
  }

  Future<void> _editTransaction(int? id) async {
    if (id == null) return;
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AddTransactionScreen(editId: id)),
    );
    if (result == true) _loadData();
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: _filterStart != null && _filterEnd != null
          ? DateTimeRange(start: _filterStart!, end: _filterEnd!)
          : DateTimeRange(
              start: DateTime(now.year, now.month, 1),
              end: now,
            ),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.primary,
                ),
          ),
          child: child!,
        );
      },
    );

    if (picked == null) return;

    setState(() {
      _filterStart = picked.start;
      _filterEnd = picked.end;
      _loading = true;
    });
    _loadData();
  }

  void _clearDateFilter() {
    setState(() {
      _filterStart = null;
      _filterEnd = null;
      _loading = true;
    });
    _loadData();
  }

  String _dateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final txDay = DateTime(date.year, date.month, date.day);
    final diff = today.difference(txDay).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';

    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  String _timeOfDay(DateTime date) {
    final hour = date.hour;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final h = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '$h:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppState.of(context);

    List<HistoryTransaction> applyFilter(List<HistoryTransaction> items) {
      return switch (_filter) {
        HistoryFilter.all => items,
        HistoryFilter.income => items.where((e) => e.isIncome).toList(),
        HistoryFilter.expense => items.where((e) => !e.isIncome).toList(),
        HistoryFilter.pending => <HistoryTransaction>[],
      };
    }

    Widget group(String title, List<HistoryTransaction> items) {
      final visible = applyFilter(items);
      if (visible.isEmpty) return const SizedBox.shrink();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
          ),
          const SizedBox(height: 12),
          for (final tx in visible) ...[
            Dismissible(
              key: ValueKey(tx.id ?? tx.title + tx.amountText),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.delete_outline, color: AppColors.error),
              ),
              onDismissed: (_) => _deleteTransaction(tx.id),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _editTransaction(tx.id),
                child: HistoryTransactionTile(transaction: tx),
              ),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),
        ],
      );
    }

    final balance = _monthIncome - _monthExpense;
    final hasDateFilter = _filterStart != null && _filterEnd != null;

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
                          )
                        else
                          const SizedBox(width: 48),
                        Expanded(
                          child: Text(
                            'Transaction History',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),
                        IconButton(
                          onPressed: _pickDateRange,
                          icon: Icon(
                            hasDateFilter ? Icons.filter_alt : Icons.filter_alt_outlined,
                            color: hasDateFilter ? AppColors.primary : null,
                          ),
                        ),
                      ],
                    ),
                    if (hasDateFilter)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${_dateLabel(_filterStart!)} – ${_dateLabel(_filterEnd!)}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  InkWell(
                                    onTap: _clearDateFilter,
                                    child: const Icon(Icons.close, size: 16, color: AppColors.primary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 10),
                    MonthOverviewCard(
                      monthLabel: hasDateFilter ? 'Filtered Period' : 'This Month',
                      balanceText: appState.formatCompact(balance),
                      incomeText: appState.formatCompact(_monthIncome),
                      expenseText: appState.formatCompact(_monthExpense),
                    ),
                    const SizedBox(height: 14),
                    FilterTabs(
                      value: _filter,
                      onChanged: (v) => setState(() => _filter = v),
                    ),
                    const SizedBox(height: 16),
                    if (_groupOrder.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 40),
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
                            ],
                          ),
                        ),
                      )
                    else
                      for (final label in _groupOrder)
                        group(label, _groups[label]!),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
      ),
    );
  }
}
