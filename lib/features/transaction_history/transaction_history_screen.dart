import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'models/history_filter.dart';
import 'models/history_transaction.dart';
import 'widgets/filter_tabs.dart';
import 'widgets/history_transaction_tile.dart';
import 'widgets/month_overview_card.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() => _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  HistoryFilter _filter = HistoryFilter.all;

  @override
  Widget build(BuildContext context) {
    final today = <HistoryTransaction>[
      const HistoryTransaction(
        title: 'Coffee Shop',
        subtitle: 'Food & Drink • 2:30 PM',
        amountText: '-\$8.50',
        isIncome: false,
        icon: Icons.coffee_outlined,
        iconBg: Color(0xFFE5F4FF),
        iconColor: Color(0xFF1976D2),
      ),
      const HistoryTransaction(
        title: 'Salary Deposit',
        subtitle: 'Salary • 9:00 AM',
        amountText: '+\$3,500.00',
        isIncome: true,
        icon: Icons.account_balance_wallet_outlined,
        iconBg: Color(0xFFE8F5E9),
        iconColor: AppColors.success,
      ),
      const HistoryTransaction(
        title: 'Grocery Store',
        subtitle: 'Shopping • 5:45 PM',
        amountText: '-\$156.80',
        isIncome: false,
        icon: Icons.shopping_cart_outlined,
        iconBg: Color(0xFFFFE5E5),
        iconColor: AppColors.error,
      ),
    ];

    final yesterday = <HistoryTransaction>[
      const HistoryTransaction(
        title: 'Gas Station',
        subtitle: 'Transportation • 4:20 PM',
        amountText: '-\$45.20',
        isIncome: false,
        icon: Icons.local_gas_station_outlined,
        iconBg: Color(0xFFFFF4E5),
        iconColor: Color(0xFFF57C00),
      ),
      const HistoryTransaction(
        title: 'Lunch Restaurant',
        subtitle: 'Food & Drink • 1:15 PM',
        amountText: '-\$28.90',
        isIncome: false,
        icon: Icons.restaurant_outlined,
        iconBg: Color(0xFFE5F4FF),
        iconColor: Color(0xFF1976D2),
      ),
    ];

    final dec13 = <HistoryTransaction>[
      const HistoryTransaction(
        title: 'Freelance Payment',
        subtitle: 'Income • 11:30 AM',
        amountText: '+\$730.00',
        isIncome: true,
        icon: Icons.description_outlined,
        iconBg: Color(0xFFF3E5F5),
        iconColor: Color(0xFF7B1FA2),
      ),
      const HistoryTransaction(
        title: 'Online Shopping',
        subtitle: 'Shopping • 3:45 PM',
        amountText: '-\$89.99',
        isIncome: false,
        icon: Icons.shopping_bag_outlined,
        iconBg: Color(0xFFFFE5E5),
        iconColor: AppColors.error,
      ),
    ];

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
            HistoryTransactionTile(transaction: tx),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),
        ],
      );
    }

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
                      'Transaction History',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.filter_alt_outlined),
                    color: AppColors.textPrimary,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const MonthOverviewCard(
                monthLabel: 'This Month',
                balanceText: '\$2,383.00',
                incomeText: '\$4,230',
                expenseText: '\$1,847',
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 0),
                child: FilterTabs(
                  value: _filter,
                  onChanged: (v) => setState(() => _filter = v),
                ),
              ),
              const SizedBox(height: 16),
              group('Today', today),
              group('Yesterday', yesterday),
              group('Dec 13, 2024', dec13),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }
}
