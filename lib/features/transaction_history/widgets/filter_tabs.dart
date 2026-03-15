import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../models/history_filter.dart';

class FilterTabs extends StatelessWidget {
  final HistoryFilter value;
  final ValueChanged<HistoryFilter> onChanged;

  const FilterTabs({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _TabChip(
            label: 'All',
            selected: value == HistoryFilter.all,
            onTap: () => onChanged(HistoryFilter.all),
          ),
          const SizedBox(width: 10),
          _TabChip(
            label: 'Income',
            selected: value == HistoryFilter.income,
            onTap: () => onChanged(HistoryFilter.income),
          ),
          const SizedBox(width: 10),
          _TabChip(
            label: 'Expense',
            selected: value == HistoryFilter.expense,
            onTap: () => onChanged(HistoryFilter.expense),
          ),
          const SizedBox(width: 10),
          _TabChip(
            label: 'Pending',
            selected: value == HistoryFilter.pending,
            onTap: () => onChanged(HistoryFilter.pending),
          ),
        ],
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: selected
              ? const LinearGradient(
                  colors: [AppColors.primary, Color(0xFF5B54E8)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                )
              : null,
          color: selected ? null : Colors.white,
          border: selected ? null : Border.all(color: AppColors.divider, width: 1),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
        ),
      ),
    );
  }
}
