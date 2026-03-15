import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'widgets/profile_card.dart';
import 'widgets/settings_nav_tile.dart';
import 'widgets/settings_section_header.dart';
import 'widgets/settings_toggle_tile.dart';

class SettingsScreen extends StatefulWidget {
  final bool showBack;

  const SettingsScreen({super.key, this.showBack = true});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _darkMode = false;
  bool _appLock = false;
  bool _biometric = true;

  @override
  Widget build(BuildContext context) {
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
                      color: AppColors.textPrimary,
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
                    color: AppColors.textPrimary,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const ProfileCard(
                initials: 'JD',
                name: 'John Doe',
                email: 'john.doe@email.com',
              ),
              const SizedBox(height: 14),
              SettingsNavTile(
                icon: Icons.language_rounded,
                iconBg: const Color(0xFFE5F4FF),
                iconColor: const Color(0xFF1976D2),
                title: 'Currency',
                subtitle: 'US Dollar (USD)',
                onTap: () {},
              ),
              const SizedBox(height: 12),
              SettingsToggleTile(
                icon: Icons.nights_stay_outlined,
                iconBg: const Color(0xFFF3E5F5),
                iconColor: const Color(0xFF7B1FA2),
                title: 'Dark Mode',
                subtitle: _darkMode ? 'Enabled' : 'Disabled',
                value: _darkMode,
                onChanged: (v) => setState(() => _darkMode = v),
              ),
              const SettingsSectionHeader(title: 'Security'),
              SettingsToggleTile(
                icon: Icons.lock_outline_rounded,
                iconBg: const Color(0xFFFFE5E5),
                iconColor: AppColors.error,
                title: 'App Lock (PIN)',
                subtitle: 'Protect app with PIN',
                value: _appLock,
                onChanged: (v) => setState(() => _appLock = v),
              ),
              const SizedBox(height: 12),
              SettingsToggleTile(
                icon: Icons.fingerprint,
                iconBg: const Color(0xFFE8F5E9),
                iconColor: AppColors.success,
                title: 'Biometric Login',
                subtitle: 'Use fingerprint',
                value: _biometric,
                onChanged: (v) => setState(() => _biometric = v),
              ),
              const SettingsSectionHeader(title: 'Data'),
              SettingsNavTile(
                icon: Icons.file_download_outlined,
                iconBg: const Color(0xFFFFF4E5),
                iconColor: const Color(0xFFF57C00),
                title: 'Export Data',
                subtitle: 'Download CSV/Excel file',
                onTap: () {},
              ),
              const SizedBox(height: 12),
              SettingsNavTile(
                icon: Icons.cloud_outlined,
                iconBg: const Color(0xFFE5F4FF),
                iconColor: const Color(0xFF1976D2),
                title: 'Backup & Sync',
                subtitle: 'Last backup: Today',
                onTap: () {},
              ),
              const SettingsSectionHeader(title: 'About'),
              const SettingsNavTile(
                icon: Icons.info_outline_rounded,
                iconBg: Color(0xFFF5F5F5),
                iconColor: AppColors.textSecondary,
                title: 'App Version',
                subtitle: 'v1.2.5',
                trailingText: 'Update',
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }
}
