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

  // Month/year navigation
  late int _selectedYear;
  late int _selectedMonth; // 0 = All months

  double _periodIncome = 0;
  double _periodExpense = 0;

  DateTime? _selectedDay; // null = show whole month

  final Map<String, List<HistoryTransaction>> _groups = {};
  final List<String> _groupOrder = [];
  bool _loading = true;

  static const _monthNames = [
    'All', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedYear = now.year;
    _selectedMonth = now.month;
    _loadData();
  }

  void refresh() => _loadData();

  Future<void> _loadData() async {
    DateTime start;
    DateTime end;

    if (_selectedDay != null) {
      // Day filter overrides month filter
      start = DateTime(_selectedDay!.year, _selectedDay!.month, _selectedDay!.day);
      end = DateTime(_selectedDay!.year, _selectedDay!.month, _selectedDay!.day, 23, 59, 59);
    } else if (_selectedMonth == 0) {
      // All months of the selected year
      start = DateTime(_selectedYear, 1, 1);
      end = DateTime(_selectedYear, 12, 31, 23, 59, 59);
    } else {
      start = DateTime(_selectedYear, _selectedMonth, 1);
      end = DateTime(_selectedYear, _selectedMonth + 1, 0, 23, 59, 59);
    }

    final income = await _repo.getTotalIncome(start: start, end: end);
    final expense = await _repo.getTotalExpense(start: start, end: end);

    final all = await _repo.getByDateRange(start, end);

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
            ? '+ETB ${tx.amount.toStringAsFixed(2)}'
            : '-ETB ${tx.amount.toStringAsFixed(2)}',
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
      _periodIncome = income;
      _periodExpense = expense;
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

  void _prevMonth() {
    setState(() {
      if (_selectedMonth == 0) {
        // "All" → go to December of previous year
        _selectedYear--;
        _selectedMonth = 12;
      } else if (_selectedMonth == 1) {
        _selectedMonth = 0; // "All" of current year
      } else {
        _selectedMonth--;
      }
      _loading = true;
    });
    _loadData();
  }

  void _nextMonth() {
    final now = DateTime.now();
    setState(() {
      if (_selectedMonth == 0) {
        // "All" → go to January of next year
        _selectedMonth = 1;
        _selectedYear++;
      } else if (_selectedMonth == 12) {
        _selectedMonth = 0; // go to "All" of same year
      } else {
        // Don't go past current month
        if (_selectedYear == now.year && _selectedMonth >= now.month) return;
        _selectedMonth++;
      }
      _loading = true;
    });
    _loadData();
  }

  void _pickYear() async {
    final now = DateTime.now();
    // Build a list of years from the earliest transaction year to now
    final years = List<int>.generate(now.year - 2020 + 1, (i) => 2020 + i).reversed.toList();

    final picked = await showModalBottomSheet<int>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 16),
              Text('Select Year',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ...years.map((year) => ListTile(
                title: Text('$year', textAlign: TextAlign.center),
                trailing: year == _selectedYear
                    ? const Icon(Icons.check_circle, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.pop(context, year),
              )),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );

    if (picked != null && picked != _selectedYear) {
      setState(() {
        _selectedYear = picked;
        _loading = true;
      });
      _loadData();
    }
  }

  String get _periodLabel {
    if (_selectedDay != null) {
      return '${_monthNames[_selectedDay!.month]} ${_selectedDay!.day}, ${_selectedDay!.year}';
    }
    if (_selectedMonth == 0) return '$_selectedYear (All)';
    return '${_monthNames[_selectedMonth]} $_selectedYear';
  }

  int get _transactionCount {
    int count = 0;
    for (final list in _groups.values) {
      count += list.length;
    }
    return count;
  }

  String _dateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final txDay = DateTime(date.year, date.month, date.day);
    final diff = today.difference(txDay).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';

    return '${_monthNames[date.month]} ${date.day}, ${date.year}';
  }

  String _timeOfDay(DateTime date) {
    final hour = date.hour;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final h = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '$h:$minute $period';
  }

  void _setDay(DateTime day) {
    setState(() {
      _selectedDay = day;
      _selectedYear = day.year;
      _selectedMonth = day.month;
      _loading = true;
    });
    _loadData();
  }

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDay ?? now,
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (picked != null) {
      _setDay(picked);
    }
  }

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  bool _isYesterday(DateTime d) {
    final y = DateTime.now().subtract(const Duration(days: 1));
    return d.year == y.year && d.month == y.month && d.day == y.day;
  }

  Widget _dayChip(String label, VoidCallback onTap, bool active) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: active
              ? const LinearGradient(
                  colors: [AppColors.primary, Color(0xFF5B54E8)],
                )
              : null,
          border: active
              ? null
              : Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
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

    final balance = _periodIncome - _periodExpense;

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
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),

                  // Month/Year selector
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: _prevMonth,
                          icon: const Icon(Icons.chevron_left_rounded, size: 28),
                        ),
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: _pickYear,
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    _periodLabel,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16,
                                          color: AppColors.primary,
                                        ),
                                  ),
                                  Text(
                                    '$_transactionCount transactions',
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: AppColors.textTertiary,
                                          fontSize: 12,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _nextMonth,
                          icon: const Icon(Icons.chevron_right_rounded, size: 28),
                        ),
                      ],
                    ),
                  ),

                  // Month tabs (quick month jump)
                  SizedBox(
                    height: 38,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: 13, // "All" + 12 months
                      itemBuilder: (context, index) {
                        final selected = _selectedMonth == index;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () {
                              setState(() {
                                _selectedMonth = index;
                                _loading = true;
                              });
                              _loadData();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                gradient: selected
                                    ? const LinearGradient(
                                        colors: [AppColors.primary, Color(0xFF5B54E8)],
                                      )
                                    : null,
                                border: selected
                                    ? null
                                    : Border.all(color: Theme.of(context).dividerColor),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                _monthNames[index],
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: selected ? Colors.white : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Day filter row
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                    child: SizedBox(
                      height: 36,
                      child: Row(
                        children: [
                          _dayChip('Today', () {
                            final now = DateTime.now();
                            _setDay(DateTime(now.year, now.month, now.day));
                          }, _selectedDay != null && _isToday(_selectedDay!)),
                          const SizedBox(width: 8),
                          _dayChip('Yesterday', () {
                            final y = DateTime.now().subtract(const Duration(days: 1));
                            _setDay(DateTime(y.year, y.month, y.day));
                          }, _selectedDay != null && _isYesterday(_selectedDay!)),
                          const SizedBox(width: 8),
                          _dayChip('Pick Date', () => _pickDay(), _selectedDay != null && !_isToday(_selectedDay!) && !_isYesterday(_selectedDay!)),
                          const Spacer(),
                          if (_selectedDay != null)
                            InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () {
                                setState(() {
                                  _selectedDay = null;
                                  _loading = true;
                                });
                                _loadData();
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  color: AppColors.error.withValues(alpha: 0.1),
                                ),
                                child: const Text(
                                  'Clear',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.error,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Overview card
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: MonthOverviewCard(
                      monthLabel: _periodLabel,
                      balanceText: appState.formatCompact(balance),
                      incomeText: appState.formatCompact(_periodIncome),
                      expenseText: appState.formatCompact(_periodExpense),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Type filter
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: FilterTabs(
                      value: _filter,
                      onChanged: (v) => setState(() => _filter = v),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Transaction list
                  Expanded(
                    child: _groupOrder.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.receipt_long_outlined, size: 48, color: AppColors.textTertiary),
                                const SizedBox(height: 12),
                                Text(
                                  'No transactions for $_periodLabel',
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ],
                            ),
                          )
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                            children: [
                              for (final label in _groupOrder)
                                group(label, _groups[label]!),
                            ],
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}
