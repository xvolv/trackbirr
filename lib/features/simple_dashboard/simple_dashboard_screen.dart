import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../data/sms_parser.dart';
import '../../data/sms_service.dart';
import 'dart:async';

/// A single-page experience that just shows the latest SMS messages
/// (sender, body, date). It requests permission on first load and lets
/// the user retry if access was denied.
class SimpleDashboardScreen extends StatefulWidget {
  const SimpleDashboardScreen({super.key});

  @override
  State<SimpleDashboardScreen> createState() => _SimpleDashboardScreenState();
}

class _SimpleDashboardScreenState extends State<SimpleDashboardScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  bool _loading = true;
  bool _permissionDenied = false;
  String? _error;
  List<ParsedSms> _messages = const [];
  late final TabController _tabController;
  // Filters for tabs: 'all' or 'today'
  String _incomeFilter = 'all';
  String _expenseFilter = 'all';
  Timer? _poller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 2, vsync: this);
    _load();
    _startAutoRefresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poller?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load(showProgress: false);
      _startAutoRefresh();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _poller?.cancel();
    }
  }

  void _startAutoRefresh() {
    _poller?.cancel();
    _poller = Timer.periodic(const Duration(seconds: 5), (_) {
      _load(showProgress: false);
    });
  }

  Future<void> _load({bool showProgress = true}) async {
    if (showProgress) {
      setState(() {
        _loading = true;
        _error = null;
        _permissionDenied = false;
      });
    }

    try {
      final hasPermission = await SmsService.hasPermission();
      if (!hasPermission) {
        final granted = await SmsService.requestPermission();
        if (!granted) {
          if (!mounted) return;
          setState(() {
            _permissionDenied = true;
            _loading = false;
          });
          return;
        }
      }

      final rawMessages = await SmsService.getSms();
      final parsed = <ParsedSms>[];
      for (final msg in rawMessages) {
        final result = SmsParser.parse(msg.body, messageDate: msg.date);
        // Keep only CBE or Telebirr messages that were successfully parsed.
        if (result != null &&
            (result.bank == 'CBE' || result.bank == 'Telebirr')) {
          parsed.add(result);
        }
      }
      if (!mounted) return;
      setState(() {
        _messages = parsed;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to read SMS: $e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _load,
            tooltip: 'Reload',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Received (Credit)'),
            Tab(text: 'Sent (Debit)'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: [
                    _FilterChip(
                      label: 'All',
                      selected: _incomeFilter == 'all',
                      onTap: () => setState(() => _incomeFilter = 'all'),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Today',
                      selected: _incomeFilter == 'today',
                      onTap: () => setState(() => _incomeFilter = 'today'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _buildBody(
                  filter: 'income',
                  dateFilter: _incomeFilter,
                ),
              ),
            ],
          ),
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: [
                    _FilterChip(
                      label: 'All',
                      selected: _expenseFilter == 'all',
                      onTap: () => setState(() => _expenseFilter = 'all'),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Today',
                      selected: _expenseFilter == 'today',
                      onTap: () => setState(() => _expenseFilter = 'today'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _buildBody(
                  filter: 'expense',
                  dateFilter: _expenseFilter,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBody({required String filter, String dateFilter = 'all'}) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_permissionDenied) {
      return _MessageState(
        icon: Icons.sms_failed_outlined,
        text: 'SMS permission is required.\nTap below to allow access.',
        actionLabel: 'Allow SMS',
        onAction: _load,
      );
    }

    if (_error != null) {
      return _MessageState(
        icon: Icons.error_outline,
        text: _error!,
        actionLabel: 'Try again',
        onAction: _load,
      );
    }

    final filtered = _messages.where((m) {
      if (m.type != filter) return false;
      if (dateFilter == 'today') {
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final msgDay = DateTime(m.date.year, m.date.month, m.date.day);
        return msgDay == today;
      }
      return true;
    }).toList();

    if (filtered.isEmpty) {
      return _MessageState(
        icon: Icons.mark_email_read_outlined,
        text: 'No ${filter == 'income' ? 'received' : 'sent'} messages yet.',
        actionLabel: 'Refresh',
        onAction: _load,
      );
    }

    return ListView.separated(
      itemCount: filtered.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final msg = filtered[index];
        final icon = SmsParser.iconForBank(msg.bank);
        final amountText = 'ETB ${msg.amount.toStringAsFixed(2)}';
        final amountColor = msg.type == 'income'
            ? AppColors.success
            : AppColors.error;
        final subtitle = _formatDate(msg.date);

        return ListTile(
          leading: CircleAvatar(
            backgroundColor: AppColors.primary.withOpacity(0.15),
            child: Icon(icon, color: AppColors.primary),
          ),
          title: Text(
            msg.senderName.isNotEmpty ? msg.senderName : msg.bank,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          trailing: Text(
            amountText,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: amountColor,
            ),
          ),
          onTap: () => _showDetail(msg),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    // e.g., "22 Mar 2026 • 11:03 PM"
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final day = date.day.toString().padLeft(2, '0');
    final month = months[date.month - 1];
    final year = date.year.toString();
    return '$day $month $year • ${_formatTime(date)}';
  }

  String _formatTime(DateTime dt) {
    int hour = dt.hour % 12;
    if (hour == 0) hour = 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  void _showDetail(ParsedSms msg) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${msg.bank} • ${msg.type == 'income' ? 'Income' : 'Expense'}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text('Amount: ETB ${msg.amount.toStringAsFixed(2)}'),
              const SizedBox(height: 4),
              Text('Date: ${_formatDate(msg.date)}'),
              const SizedBox(height: 12),
              const Text('Message body:', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(msg.rawBody),
            ],
          ),
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withOpacity(0.12) : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.primary : Colors.black87,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  final IconData icon;
  final String text;
  final String actionLabel;
  final VoidCallback onAction;

  const _MessageState({
    required this.icon,
    required this.text,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Colors.grey.shade600),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onAction,
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}
