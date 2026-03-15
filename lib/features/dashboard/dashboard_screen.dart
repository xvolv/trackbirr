import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../add_transaction/add_transaction_screen.dart';
import '../reports/reports_screen.dart';
import '../settings/settings_screen.dart';
import '../transaction_history/transaction_history_screen.dart';
import 'models/dashboard_transaction.dart';
import 'widgets/balance_card.dart';
import 'widgets/recent_transaction_tile.dart';
import 'widgets/spending_overview_card.dart';
import 'widgets/stat_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final transactions = <DashboardTransaction>[
      const DashboardTransaction(
        title: 'Grocery Store',
        subtitle: 'Shopping • Today',
        amountText: '-\$156.80',
        isIncome: false,
        icon: Icons.shopping_cart_outlined,
        iconBg: Color(0xFFFFE5E5),
        iconColor: AppColors.error,
      ),
      const DashboardTransaction(
        title: 'Coffee Shop',
        subtitle: 'Food & Drink • Today',
        amountText: '-\$8.50',
        isIncome: false,
        icon: Icons.coffee_outlined,
        iconBg: Color(0xFFE5F4FF),
        iconColor: Color(0xFF1565C0),
      ),
      const DashboardTransaction(
        title: 'Gas Station',
        subtitle: 'Transportation • Yesterday',
        amountText: '-\$45.20',
        isIncome: false,
        icon: Icons.local_gas_station_outlined,
        iconBg: Color(0xFFFFF4E5),
        iconColor: Color(0xFFEF6C00),
      ),
      const DashboardTransaction(
        title: 'Restaurant',
        subtitle: 'Dining • Yesterday',
        amountText: '-\$67.40',
        isIncome: false,
        icon: Icons.restaurant_outlined,
        iconBg: Color(0xFFE8F5E9),
        iconColor: AppColors.success,
      ),
    ];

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
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: BalanceCard(
                  balanceLabel: 'Total Balance',
                  balanceText: '\$12,847.50',
                  incomeText: '\$4,230',
                  expenseText: '\$1,847',
                ),
              ),
              const SizedBox(height: 14),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        iconBg: Color(0xFFE8F5E9),
                        iconColor: AppColors.success,
                        icon: Icons.arrow_upward_rounded,
                        label: 'Income',
                        value: '\$4,230.00',
                        deltaText: '+12.5%',
                        valueColor: AppColors.success,
                        deltaColor: AppColors.success,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        iconBg: Color(0xFFFFEBEE),
                        iconColor: AppColors.error,
                        icon: Icons.arrow_downward_rounded,
                        label: 'Expenses',
                        value: '\$1,847.00',
                        deltaText: '+8.3%',
                        valueColor: AppColors.error,
                        deltaColor: AppColors.error,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: SpendingOverviewCard(),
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
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    for (final tx in transactions) ...[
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
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AddTransactionScreen()),
            );
          },
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: const Icon(Icons.add, color: Colors.white, size: 28),
        ),
      ),
    );
  }
}
