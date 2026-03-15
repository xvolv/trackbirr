import 'package:flutter/material.dart';

import 'app_state.dart';
import 'home_shell.dart';
import 'theme/app_theme.dart';

class MoneyApp extends StatelessWidget {
  const MoneyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AppStateWidget(
      child: Builder(
        builder: (context) {
          final state = AppState.of(context);
          return MaterialApp(
            title: 'Money App',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: state.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            home: const HomeShell(),
          );
        },
      ),
    );
  }
}
