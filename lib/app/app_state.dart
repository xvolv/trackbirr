import 'package:flutter/material.dart';

import '../data/settings_repository.dart';

/// Global app settings using ChangeNotifier.
/// Lives above MaterialApp (for theme), and is injected below
/// the navigator via MaterialApp.builder so all routes can access it.
class AppSettings extends ChangeNotifier {
  final _db = SettingsRepository.instance;

  bool isDarkMode = false;
  String currencySymbol = 'ETB';
  String profileName = 'User';
  String profileEmail = '';
  bool loaded = false;

  Future<void> load() async {
    isDarkMode = await _db.getDarkMode();
    currencySymbol = await _db.getCurrency();
    profileName = await _db.getProfileName();
    profileEmail = await _db.getProfileEmail();
    loaded = true;
    notifyListeners();
  }

  void setDarkMode(bool v) {
    isDarkMode = v;
    notifyListeners();
    _db.setDarkMode(v);
  }

  void setCurrency(String v) {
    currencySymbol = v;
    notifyListeners();
    _db.setCurrency(v);
  }

  void setProfile(String name, String email) {
    profileName = name;
    profileEmail = email;
    notifyListeners();
    _db.setProfileName(name);
    _db.setProfileEmail(email);
  }

  String get _currencyPrefix => currencySymbol.length > 1 ? '$currencySymbol ' : currencySymbol;

  String formatAmount(double amount) {
    final formatted = amount.toStringAsFixed(2);
    final parts = formatted.split('.');
    final intPart = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (m) => ',',
    );
    return '$_currencyPrefix$intPart.${parts[1]}';
  }

  String formatCompact(double amount) {
    if (amount.abs() >= 1000) {
      final intStr = amount.toStringAsFixed(0).replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (m) => ',',
      );
      return '$_currencyPrefix$intStr';
    }
    return '$_currencyPrefix${amount.toStringAsFixed(2)}';
  }

  String get profileInitials {
    final parts = profileName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

/// InheritedWidget to provide AppSettings to the widget tree.
/// Placed inside MaterialApp.builder so all routes can access it.
class AppState extends InheritedNotifier<AppSettings> {
  const AppState({
    super.key,
    required AppSettings settings,
    required super.child,
  }) : super(notifier: settings);

  static AppSettings of(BuildContext context) {
    final widget = context.dependOnInheritedWidgetOfExactType<AppState>();
    return widget!.notifier!;
  }
}
