import 'package:flutter/services.dart';

class SmsService {
  static const _channel = MethodChannel('com.example.money/sms');

  /// Check if SMS permission is granted.
  static Future<bool> hasPermission() async {
    try {
      final result = await _channel.invokeMethod<bool>('hasPermission');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Request SMS permission. Returns true if granted.
  static Future<bool> requestPermission() async {
    try {
      final result = await _channel.invokeMethod<bool>('requestPermission');
      return result ?? false;
    } on PlatformException catch (e) {
      if (e.code == 'PERMISSION_DENIED') return false;
      rethrow;
    }
  }

  /// Read SMS inbox messages (pre-filtered for bank keywords on native side).
  /// Returns list of {body, address, date} maps.
  static Future<List<SmsMessage>> getSms() async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>('getSms');
      if (result == null) return [];

      return result.map((item) {
        final map = Map<String, dynamic>.from(item as Map);
        return SmsMessage(
          body: map['body'] as String? ?? '',
          address: map['address'] as String? ?? '',
          date: DateTime.fromMillisecondsSinceEpoch(
            (map['date'] as int?) ?? 0,
          ),
        );
      }).toList();
    } on PlatformException catch (e) {
      if (e.code == 'PERMISSION_DENIED') return [];
      rethrow;
    }
  }
}

class SmsMessage {
  final String body;
  final String address;
  final DateTime date;

  const SmsMessage({
    required this.body,
    required this.address,
    required this.date,
  });
}
