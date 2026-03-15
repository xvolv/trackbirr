import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../../app/app_state.dart';
import '../../app/theme/app_colors.dart';
import '../../data/transaction_repository.dart';
import 'widgets/profile_card.dart';
import 'widgets/settings_nav_tile.dart';
import 'widgets/settings_section_header.dart';
import 'widgets/settings_toggle_tile.dart';

class SettingsScreen extends StatefulWidget {
  final bool showBack;

  const SettingsScreen({super.key, this.showBack = true});

  @override
  State<SettingsScreen> createState() => SettingsScreenState();
}

class SettingsScreenState extends State<SettingsScreen> {
  void refresh() => setState(() {});

  Future<void> _editProfile() async {
    final appState = AppState.of(context);
    final nameController = TextEditingController(text: appState.profileName);
    final emailController = TextEditingController(text: appState.profileEmail);

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result == true) {
      final name = nameController.text.trim();
      final email = emailController.text.trim();
      if (name.isNotEmpty) {
        appState.setProfile(name, email);
      }
    }

    nameController.dispose();
    emailController.dispose();
  }

  Future<void> _pickCurrency() async {
    final appState = AppState.of(context);

    final currencies = [
      ('\$', 'US Dollar (USD)'),
      ('€', 'Euro (EUR)'),
      ('£', 'British Pound (GBP)'),
      ('¥', 'Japanese Yen (JPY)'),
      ('₹', 'Indian Rupee (INR)'),
      ('₽', 'Russian Ruble (RUB)'),
      ('₩', 'Korean Won (KRW)'),
      ('A\$', 'Australian Dollar (AUD)'),
      ('C\$', 'Canadian Dollar (CAD)'),
      ('Fr', 'Swiss Franc (CHF)'),
    ];

    final picked = await showModalBottomSheet<String>(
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
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Select Currency',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              for (final (symbol, label) in currencies)
                ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      symbol,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  title: Text(label),
                  trailing: appState.currencySymbol == symbol
                      ? const Icon(Icons.check_circle, color: AppColors.primary)
                      : null,
                  onTap: () => Navigator.pop(context, symbol),
                ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );

    if (picked != null) {
      appState.setCurrency(picked);
    }
  }

  String _currencyLabel(String symbol) {
    final map = {
      '\$': 'US Dollar (USD)',
      '€': 'Euro (EUR)',
      '£': 'British Pound (GBP)',
      '¥': 'Japanese Yen (JPY)',
      '₹': 'Indian Rupee (INR)',
      '₽': 'Russian Ruble (RUB)',
      '₩': 'Korean Won (KRW)',
      'A\$': 'Australian Dollar (AUD)',
      'C\$': 'Canadian Dollar (CAD)',
      'Fr': 'Swiss Franc (CHF)',
    };
    return map[symbol] ?? symbol;
  }

  Future<void> _exportData() async {
    try {
      final repo = TransactionRepository.instance;
      final transactions = await repo.getAll();

      if (transactions.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No transactions to export')),
        );
        return;
      }

      // Build CSV
      final buffer = StringBuffer();
      buffer.writeln('Date,Type,Category,Amount,Note');
      for (final tx in transactions) {
        final date = tx.date.toIso8601String().substring(0, 10);
        final note = tx.note.replaceAll(',', ';').replaceAll('"', "'");
        buffer.writeln('$date,${tx.type},${tx.categoryId},${tx.amount.toStringAsFixed(2)},"$note"');
      }

      final dir = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final file = File('${dir.path}/money_export_$timestamp.csv');
      await file.writeAsString(buffer.toString());

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Exported ${transactions.length} transactions to:\n${file.path}'),
          duration: const Duration(seconds: 5),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Export failed: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppState.of(context);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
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
                      'Settings',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.notifications_none_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ProfileCard(
                initials: appState.profileInitials,
                name: appState.profileName,
                email: appState.profileEmail.isNotEmpty
                    ? appState.profileEmail
                    : 'Tap to edit profile',
                onTap: _editProfile,
              ),
              const SizedBox(height: 14),
              SettingsNavTile(
                icon: Icons.language_rounded,
                iconBg: const Color(0xFFE5F4FF),
                iconColor: const Color(0xFF1976D2),
                title: 'Currency',
                subtitle: _currencyLabel(appState.currencySymbol),
                onTap: _pickCurrency,
              ),
              const SizedBox(height: 12),
              SettingsToggleTile(
                icon: Icons.nights_stay_outlined,
                iconBg: const Color(0xFFF3E5F5),
                iconColor: const Color(0xFF7B1FA2),
                title: 'Dark Mode',
                subtitle: appState.isDarkMode ? 'Enabled' : 'Disabled',
                value: appState.isDarkMode,
                onChanged: (v) => appState.setDarkMode(v),
              ),
              const SettingsSectionHeader(title: 'Data'),
              SettingsNavTile(
                icon: Icons.file_download_outlined,
                iconBg: const Color(0xFFFFF4E5),
                iconColor: const Color(0xFFF57C00),
                title: 'Export Data',
                subtitle: 'Download CSV file',
                onTap: _exportData,
              ),
              const SettingsSectionHeader(title: 'About'),
              const SettingsNavTile(
                icon: Icons.info_outline_rounded,
                iconBg: Color(0xFFF5F5F5),
                iconColor: AppColors.textSecondary,
                title: 'App Version',
                subtitle: 'v1.0.0',
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }
}
