import 'package:flutter/material.dart';

class CategoryInfo {
  final String id;
  final String label;
  final IconData icon;
  final Color bg;
  final Color fg;

  const CategoryInfo({
    required this.id,
    required this.label,
    required this.icon,
    required this.bg,
    required this.fg,
  });
}

class CategoryRegistry {
  CategoryRegistry._();

  static const List<CategoryInfo> all = [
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
      id: 'salary',
      label: 'Salary',
      icon: Icons.account_balance_wallet_outlined,
      bg: Color(0xFFE8F5E9),
      fg: Color(0xFF2E7D32),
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

  static final Map<String, CategoryInfo> _map = {
    for (final c in all) c.id: c,
  };

  static CategoryInfo get(String id) {
    return _map[id] ?? all.last; // fallback to 'other'
  }
}
