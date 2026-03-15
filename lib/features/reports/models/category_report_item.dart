import 'package:flutter/material.dart';

class CategoryReportItem {
  final String title;
  final String subtitle;
  final String amountText;
  final double progress;
  final IconData icon;
  final Color iconBg;
  final Color accent;

  const CategoryReportItem({
    required this.title,
    required this.subtitle,
    required this.amountText,
    required this.progress,
    required this.icon,
    required this.iconBg,
    required this.accent,
  });
}
