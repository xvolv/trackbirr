import 'package:flutter/material.dart';

import 'app_state.dart';
import 'home_shell.dart';
import 'theme/app_theme.dart';

class MoneyApp extends StatefulWidget {
  const MoneyApp({super.key});

  @override
  State<MoneyApp> createState() => _MoneyAppState();
}

class _MoneyAppState extends State<MoneyApp> {
  final _settings = AppSettings();

  @override
  void initState() {
    super.initState();
    _settings.load();
  }

  @override
  Widget build(BuildContext context) {
    // ListenableBuilder at the top level only for theme switching.
    // The InheritedWidget is injected below the navigator via builder.
    return ListenableBuilder(
      listenable: _settings,
      builder: (context, _) {
        if (!_settings.loaded) {
          return const MaterialApp(
            home: Scaffold(body: Center(child: CircularProgressIndicator())),
          );
        }

        return MaterialApp(
          title: 'Money App',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: _settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          // builder wraps the navigator, so AppState is available to all routes
          builder: (context, child) {
            return AppState(
              settings: _settings,
              child: child!,
            );
          },
          home: const HomeShell(),
        );
      },
    );
  }
}
