import 'package:flutter/material.dart';

import 'models/transaction.dart';

/// Parsed result from an SMS message
class ParsedSms {
  final String senderName;
  final String bank;
  final double amount;
  final String type; // 'income' or 'expense'
  final String note;
  final DateTime date;
  final String rawBody;
  final String categoryId;

  const ParsedSms({
    required this.senderName,
    required this.bank,
    required this.amount,
    required this.type,
    required this.note,
    required this.date,
    required this.rawBody,
    required this.categoryId,
  });

  Transaction toTransaction() {
    return Transaction(
      amount: amount,
      type: type,
      categoryId: categoryId,
      note: note,
      date: date,
    );
  }
}

class SmsParser {
  SmsParser._();

  /// Try to parse a bank transaction SMS. Returns null if not a transaction.
  static ParsedSms? parse(String body, {DateTime? messageDate}) {
    // Try Telebirr first, then CBE
    return _parseTelebirr(body, messageDate) ?? _parseCBE(body, messageDate);
  }

  // ─── Telebirr ──────────────────────────────────────────────

  static ParsedSms? _parseTelebirr(String body, DateTime? messageDate) {
    if (!body.toLowerCase().contains('telebirr')) return null;

    // --- Transfer (expense) ---
    // "You have transferred ETB 100.00 to Abel Mulata ... on 15/03/2026 09:11:05"
    final transferRe = RegExp(
      r'transferred\s+ETB\s+([\d,]+\.?\d*)\s+to\s+(.+?)\s*[\(\n]',
      caseSensitive: false,
    );
    final transferMatch = transferRe.firstMatch(body);
    if (transferMatch != null) {
      final amount = _parseAmount(transferMatch.group(1)!);
      final recipient = transferMatch.group(2)!.trim();
      final date = _parseDate(body) ?? messageDate ?? DateTime.now();

      return ParsedSms(
        senderName: recipient,
        bank: 'Telebirr',
        amount: amount,
        type: 'expense',
        note: 'Transfer to $recipient (Telebirr)',
        date: date,
        rawBody: body,
        categoryId: 'transfer',
      );
    }

    // --- Received (income) ---
    // "You have received ETB 500.00 from ..."
    final receiveRe = RegExp(
      r'received\s+ETB\s+([\d,]+\.?\d*)\s+from\s+(.+?)[\.\,\n]',
      caseSensitive: false,
    );
    final receiveMatch = receiveRe.firstMatch(body);
    if (receiveMatch != null) {
      final amount = _parseAmount(receiveMatch.group(1)!);
      final sender = receiveMatch.group(2)!.trim();
      final date = _parseDate(body) ?? messageDate ?? DateTime.now();

      return ParsedSms(
        senderName: sender,
        bank: 'Telebirr',
        amount: amount,
        type: 'income',
        note: 'Received from $sender (Telebirr)',
        date: date,
        rawBody: body,
        categoryId: 'salary',
      );
    }

    // --- Payment (expense) ---
    // "paid ETB 150.00 to ..."
    final paidRe = RegExp(
      r'paid\s+ETB\s+([\d,]+\.?\d*)\s+to\s+(.+?)[\.\,\n\(]',
      caseSensitive: false,
    );
    final paidMatch = paidRe.firstMatch(body);
    if (paidMatch != null) {
      final amount = _parseAmount(paidMatch.group(1)!);
      final recipient = paidMatch.group(2)!.trim();
      final date = _parseDate(body) ?? messageDate ?? DateTime.now();

      return ParsedSms(
        senderName: recipient,
        bank: 'Telebirr',
        amount: amount,
        type: 'expense',
        note: 'Payment to $recipient (Telebirr)',
        date: date,
        rawBody: body,
        categoryId: 'shopping',
      );
    }

    return null;
  }

  // ─── CBE (Commercial Bank of Ethiopia) ────────────────────

  static ParsedSms? _parseCBE(String body, DateTime? messageDate) {
    if (!body.toLowerCase().contains('cbe')) return null;

    // --- Credited (income) ---
    // "has been Credited with ETB 2,000.00 from Salhdin Asefa, on 13/03/2026 at 16:29:38"
    final creditRe = RegExp(
      r'Credited\s+with\s+ETB\s+([\d,]+\.?\d*)\s+from\s+(.+?),\s+on\s+',
      caseSensitive: false,
    );
    final creditMatch = creditRe.firstMatch(body);
    if (creditMatch != null) {
      final amount = _parseAmount(creditMatch.group(1)!);
      final sender = creditMatch.group(2)!.trim();
      final date = _parseDate(body) ?? messageDate ?? DateTime.now();

      return ParsedSms(
        senderName: sender,
        bank: 'CBE',
        amount: amount,
        type: 'income',
        note: 'From $sender (CBE)',
        date: date,
        rawBody: body,
        categoryId: 'salary',
      );
    }

    // --- Debited (expense) ---
    // "has been Debited with ETB 500.00 ... on 13/03/2026"
    final debitRe = RegExp(
      r'Debited\s+with\s+ETB\s+([\d,]+\.?\d*)',
      caseSensitive: false,
    );
    final debitMatch = debitRe.firstMatch(body);
    if (debitMatch != null) {
      final amount = _parseAmount(debitMatch.group(1)!);
      final date = _parseDate(body) ?? messageDate ?? DateTime.now();

      // Try to extract recipient if present
      final toRe = RegExp(r'to\s+(.+?)[\.,\n]', caseSensitive: false);
      final toMatch = toRe.firstMatch(body);
      final recipient = toMatch?.group(1)?.trim() ?? 'Unknown';

      return ParsedSms(
        senderName: recipient,
        bank: 'CBE',
        amount: amount,
        type: 'expense',
        note: 'Debit${recipient != 'Unknown' ? " to $recipient" : ""} (CBE)',
        date: date,
        rawBody: body,
        categoryId: 'transfer',
      );
    }

    return null;
  }

  // ─── Helpers ──────────────────────────────────────────────

  static double _parseAmount(String raw) {
    return double.tryParse(raw.replaceAll(',', '')) ?? 0;
  }

  /// Extracts date from a string like "on 15/03/2026 09:11:05" or "on 13/03/2026 at 16:29:38"
  static DateTime? _parseDate(String body) {
    final dateRe = RegExp(
      r'on\s+(\d{2}/\d{2}/\d{4})\s+(?:at\s+)?(\d{2}:\d{2}:\d{2})',
    );
    final match = dateRe.firstMatch(body);
    if (match == null) return null;

    final dateParts = match.group(1)!.split('/');
    final timeParts = match.group(2)!.split(':');

    return DateTime(
      int.parse(dateParts[2]),       // year
      int.parse(dateParts[1]),       // month
      int.parse(dateParts[0]),       // day
      int.parse(timeParts[0]),       // hour
      int.parse(timeParts[1]),       // minute
      int.parse(timeParts[2]),       // second
    );
  }

  /// Check if a category needs to exist in CategoryRegistry.
  /// We reuse existing categories: salary (income), transfer, shopping, etc.
  static IconData iconForBank(String bank) {
    switch (bank) {
      case 'Telebirr':
        return Icons.phone_android;
      case 'CBE':
        return Icons.account_balance;
      default:
        return Icons.sms;
    }
  }
}
