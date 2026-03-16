import 'package:sqflite/sqflite.dart';

import 'database_helper.dart';

class SettingsRepository {
  SettingsRepository._();
  static final SettingsRepository instance = SettingsRepository._();

  Future<void> set(String key, String value) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> get(String key) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<bool> getBool(String key, {bool defaultValue = false}) async {
    final val = await get(key);
    if (val == null) return defaultValue;
    return val == '1' || val == 'true';
  }

  Future<void> setBool(String key, bool value) async {
    await set(key, value ? '1' : '0');
  }

  // Convenience methods
  Future<bool> getDarkMode() => getBool('dark_mode');
  Future<void> setDarkMode(bool v) => setBool('dark_mode', v);

  Future<String> getCurrency() async => (await get('currency')) ?? 'ETB';
  Future<void> setCurrency(String v) => set('currency', v);

  Future<String> getProfileName() async => (await get('profile_name')) ?? 'User';
  Future<void> setProfileName(String v) => set('profile_name', v);

  Future<String> getProfileEmail() async => (await get('profile_email')) ?? '';
  Future<void> setProfileEmail(String v) => set('profile_email', v);

  // Auth
  Future<String?> getPinHash() => get('pin_hash');
  Future<void> setPinHash(String v) => set('pin_hash', v);

  Future<bool> getBiometricEnabled() => getBool('biometric_enabled');
  Future<void> setBiometricEnabled(bool v) => setBool('biometric_enabled', v);

  Future<bool> hasPin() async => (await getPinHash()) != null;
}
