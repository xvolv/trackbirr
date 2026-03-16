import 'package:flutter/material.dart';

import '../features/dashboard/dashboard_screen.dart';
import '../features/reports/reports_screen.dart';
import '../features/budget/budget_screen.dart';
import '../features/income_plan/income_plan_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/transaction_history/transaction_history_screen.dart';

enum HomeTab {
  dashboard,
  history,
  reports,
  budget,
  income,
  settings,
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  HomeTab _tab = HomeTab.dashboard;

  final _dashboardKey = GlobalKey<DashboardScreenState>();
  final _historyKey = GlobalKey<TransactionHistoryScreenState>();
  final _reportsKey = GlobalKey<ReportsScreenState>();
  final _budgetKey = GlobalKey<BudgetScreenState>();
  final _incomeKey = GlobalKey<IncomePlanScreenState>();
  final _settingsKey = GlobalKey<SettingsScreenState>();

  int get _index => _tab.index;

  void _onTabChanged(int i) {
    final newTab = HomeTab.values[i];
    setState(() => _tab = newTab);

    // Refresh the selected tab's data
    switch (newTab) {
      case HomeTab.dashboard:
        _dashboardKey.currentState?.refresh();
        break;
      case HomeTab.history:
        _historyKey.currentState?.refresh();
        break;
      case HomeTab.reports:
        _reportsKey.currentState?.refresh();
        break;
      case HomeTab.budget:
        _budgetKey.currentState?.refresh();
        break;
      case HomeTab.income:
        _incomeKey.currentState?.refresh();
        break;
      case HomeTab.settings:
        _settingsKey.currentState?.refresh();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          DashboardScreen(key: _dashboardKey),
          TransactionHistoryScreen(key: _historyKey, showBack: false),
          ReportsScreen(key: _reportsKey, showBack: false),
          BudgetScreen(key: _budgetKey, showBack: false),
          IncomePlanScreen(key: _incomeKey, showBack: false),
          SettingsScreen(key: _settingsKey, showBack: false),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        type: BottomNavigationBarType.fixed,
        onTap: _onTabChanged,
        selectedItemColor: const Color(0xFF6C63FF),
        unselectedItemColor: const Color(0xFF9E9E9E),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long_rounded),
            label: 'History',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_outlined),
            activeIcon: Icon(Icons.bar_chart_rounded),
            label: 'Reports',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.account_balance_wallet_outlined),
            activeIcon: Icon(Icons.account_balance_wallet_rounded),
            label: 'Budget',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.trending_up_outlined),
            activeIcon: Icon(Icons.trending_up_rounded),
            label: 'Income',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            activeIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
