import 'package:flutter/material.dart';

class HistoryTransaction {
  final int? id;
  final String title;
  final String subtitle;
  final String amountText;
  final bool isIncome;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;

  const HistoryTransaction({
    this.id,
    required this.title,
    required this.subtitle,
    required this.amountText,
    required this.isIncome,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
  });
}
