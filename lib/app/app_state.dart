import 'package:flutter/material.dart';

import '../data/settings_repository.dart';

class AppState extends InheritedWidget {
  final bool isDarkMode;
  final String currencySymbol;
  final String profileName;
  final String profileEmail;
  final void Function(bool) setDarkMode;
  final void Function(String) setCurrency;
  final void Function(String name, String email) setProfile;
  final VoidCallback refreshAll;

  const AppState({
    super.key,
    required super.child,
    required this.isDarkMode,
    required this.currencySymbol,
    required this.profileName,
    required this.profileEmail,
    required this.setDarkMode,
    required this.setCurrency,
    required this.setProfile,
    required this.refreshAll,
  });

  static AppState of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppState>()!;
  }

  static AppState? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppState>();
  }

  String formatAmount(double amount) {
    final formatted = amount.toStringAsFixed(2);
    // Add thousands separators
    final parts = formatted.split('.');
    final intPart = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (m) => ',',
    );
    return '$currencySymbol$intPart.${parts[1]}';
  }

  String formatCompact(double amount) {
    if (amount.abs() >= 1000) {
      final intStr = amount.toStringAsFixed(0).replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (m) => ',',
      );
      return '$currencySymbol$intStr';
    }
    return '$currencySymbol${amount.toStringAsFixed(2)}';
  }

  String get profileInitials {
    final parts = profileName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  bool updateShouldNotify(AppState oldWidget) {
    return isDarkMode != oldWidget.isDarkMode ||
        currencySymbol != oldWidget.currencySymbol ||
        profileName != oldWidget.profileName ||
        profileEmail != oldWidget.profileEmail;
  }
}

class AppStateWidget extends StatefulWidget {
  final Widget child;

  const AppStateWidget({super.key, required this.child});

  @override
  State<AppStateWidget> createState() => AppStateWidgetState();
}

class AppStateWidgetState extends State<AppStateWidget> {
  final _settings = SettingsRepository.instance;

  bool _isDarkMode = false;
  String _currency = '\$';
  String _profileName = 'User';
  String _profileEmail = '';
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final dark = await _settings.getDarkMode();
    final currency = await _settings.getCurrency();
    final name = await _settings.getProfileName();
    final email = await _settings.getProfileEmail();

    if (!mounted) return;
    setState(() {
      _isDarkMode = dark;
      _currency = currency;
      _profileName = name;
      _profileEmail = email;
      _loaded = true;
    });
  }

  void _setDarkMode(bool value) {
    setState(() => _isDarkMode = value);
    _settings.setDarkMode(value);
  }

  void _setCurrency(String value) {
    setState(() => _currency = value);
    _settings.setCurrency(value);
  }

  void _setProfile(String name, String email) {
    setState(() {
      _profileName = name;
      _profileEmail = email;
    });
    _settings.setProfileName(name);
    _settings.setProfileEmail(email);
  }

  void _refreshAll() {
    // Triggers rebuild of all children
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const MaterialApp(
        home: Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return AppState(
      isDarkMode: _isDarkMode,
      currencySymbol: _currency,
      profileName: _profileName,
      profileEmail: _profileEmail,
      setDarkMode: _setDarkMode,
      setCurrency: _setCurrency,
      setProfile: _setProfile,
      refreshAll: _refreshAll,
      child: widget.child,
    );
  }
}
