import 'package:flutter/material.dart';

class CategoryInfo {
  final String id;
  final String label;
  final IconData icon;
  final Color bg;
  final Color fg;
  final bool isIncome;

  const CategoryInfo({
    required this.id,
    required this.label,
    required this.icon,
    required this.bg,
    required this.fg,
    this.isIncome = false,
  });
}

class CategoryRegistry {
  CategoryRegistry._();

  // ─── Expense Categories ─────────────────────────────────
  static const List<CategoryInfo> _expenseCategories = [
    CategoryInfo(
      id: 'food',
      label: 'Food',
      icon: Icons.coffee_outlined,
      bg: Color(0xFFE5F4FF),
      fg: Color(0xFF1976D2),
    ),
    CategoryInfo(
      id: 'transport',
      label: 'Transport',
      icon: Icons.directions_car_filled_outlined,
      bg: Color(0xFFFFF4E5),
      fg: Color(0xFFF57C00),
    ),
    CategoryInfo(
      id: 'shopping',
      label: 'Shopping',
      icon: Icons.shopping_cart_outlined,
      bg: Color(0xFFFFE5E5),
      fg: Color(0xFFD32F2F),
    ),
    CategoryInfo(
      id: 'bills',
      label: 'Bills',
      icon: Icons.receipt_long_outlined,
      bg: Color(0xFFF3E5F5),
      fg: Color(0xFF7B1FA2),
    ),
    CategoryInfo(
      id: 'entertainment',
      label: 'Entertainment',
      icon: Icons.music_note_outlined,
      bg: Color(0xFFFFF9C4),
      fg: Color(0xFFF57F17),
    ),
    CategoryInfo(
      id: 'health',
      label: 'Health',
      icon: Icons.medical_services_outlined,
      bg: Color(0xFFE0F2F1),
      fg: Color(0xFF00796B),
    ),
    CategoryInfo(
      id: 'education',
      label: 'Education',
      icon: Icons.school_outlined,
      bg: Color(0xFFE3F2FD),
      fg: Color(0xFF1565C0),
    ),
    CategoryInfo(
      id: 'transfer',
      label: 'Transfer',
      icon: Icons.swap_horiz_rounded,
      bg: Color(0xFFE8EAF6),
      fg: Color(0xFF3949AB),
    ),
    CategoryInfo(
      id: 'other',
      label: 'Other',
      icon: Icons.more_horiz,
      bg: Color(0xFFF5F5F5),
      fg: Color(0xFF616161),
    ),
  ];

  // ─── Income Categories ──────────────────────────────────
  static const List<CategoryInfo> _incomeCategories = [
    CategoryInfo(
      id: 'salary',
      label: 'Salary',
      icon: Icons.account_balance_wallet_outlined,
      bg: Color(0xFFE8F5E9),
      fg: Color(0xFF2E7D32),
      isIncome: true,
    ),
    CategoryInfo(
      id: 'freelance',
      label: 'Freelance',
      icon: Icons.laptop_mac_outlined,
      bg: Color(0xFFE3F2FD),
      fg: Color(0xFF1565C0),
      isIncome: true,
    ),
    CategoryInfo(
      id: 'business',
      label: 'Business',
      icon: Icons.store_outlined,
      bg: Color(0xFFFFF3E0),
      fg: Color(0xFFE65100),
      isIncome: true,
    ),
    CategoryInfo(
      id: 'gift',
      label: 'Gift',
      icon: Icons.card_giftcard_outlined,
      bg: Color(0xFFFCE4EC),
      fg: Color(0xFFC62828),
      isIncome: true,
    ),
    CategoryInfo(
      id: 'investment',
      label: 'Investment',
      icon: Icons.trending_up_rounded,
      bg: Color(0xFFE0F2F1),
      fg: Color(0xFF00695C),
      isIncome: true,
    ),
    CategoryInfo(
      id: 'rental',
      label: 'Rental',
      icon: Icons.home_outlined,
      bg: Color(0xFFEDE7F6),
      fg: Color(0xFF4527A0),
      isIncome: true,
    ),
    CategoryInfo(
      id: 'bonus',
      label: 'Bonus',
      icon: Icons.star_outline_rounded,
      bg: Color(0xFFFFF8E1),
      fg: Color(0xFFF9A825),
      isIncome: true,
    ),
    CategoryInfo(
      id: 'other_income',
      label: 'Other',
      icon: Icons.more_horiz,
      bg: Color(0xFFF5F5F5),
      fg: Color(0xFF616161),
      isIncome: true,
    ),
  ];

  /// All categories (expense + income).
  static List<CategoryInfo> get all => [..._expenseCategories, ..._incomeCategories];

  /// Only expense categories.
  static List<CategoryInfo> get expenseCategories => _expenseCategories;

  /// Only income categories.
  static List<CategoryInfo> get incomeCategories => _incomeCategories;

  static final Map<String, CategoryInfo> _map = {
    for (final c in all) c.id: c,
  };

  static CategoryInfo get(String id) {
    return _map[id] ?? _expenseCategories.last; // fallback to 'other'
  }
}
