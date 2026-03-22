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
    // Try each parser in order of specificity
    return _parseTelebirr(body, messageDate)
        ?? _parseCBE(body, messageDate);
  }

  // ─── Telebirr ──────────────────────────────────────────────

  static ParsedSms? _parseTelebirr(String body, DateTime? messageDate) {
    if (!body.toLowerCase().contains('telebirr')) return null;

    // "You have transferred ETB 100.00 to Abel Mulata (2519****1109) on ..."
    // Allow "transferred" (correct) and "transfered" (common misspelling)
    final transferRe = RegExp(
      r'transferr?ed\s+ETB\s+([\d,]+\.?\d*)\s+to\s+(.+?)\s+on\s+',
      caseSensitive: false,
    );
    final transferMatch = transferRe.firstMatch(body);
    if (transferMatch != null) {
      return ParsedSms(
        senderName: transferMatch.group(2)!.trim(),
        bank: 'Telebirr',
        amount: _parseAmount(transferMatch.group(1)!),
        type: 'expense',
        note: 'Transfer to ${transferMatch.group(2)!.trim()} (Telebirr)',
        date: _parseDate(body) ?? messageDate ?? DateTime.now(),
        rawBody: body,
        categoryId: 'transfer',
      );
    }

    // "You have received ETB 500.00 from ..."
    final receiveRe = RegExp(
      r'received\s+ETB\s+([\d,]+\.?\d*)\s+from\s+(.+?)[\.\,\n]',
      caseSensitive: false,
    );
    final receiveMatch = receiveRe.firstMatch(body);
    if (receiveMatch != null) {
      return ParsedSms(
        senderName: receiveMatch.group(2)!.trim(),
        bank: 'Telebirr',
        amount: _parseAmount(receiveMatch.group(1)!),
        type: 'income',
        note: 'Received from ${receiveMatch.group(2)!.trim()} (Telebirr)',
        date: _parseDate(body) ?? messageDate ?? DateTime.now(),
        rawBody: body,
        categoryId: 'salary',
      );
    }

    // "paid ETB 150.00 to ..."
    final paidRe = RegExp(
      r'paid\s+ETB\s+([\d,]+\.?\d*)\s+to\s+(.+?)[\.\,\n\(]',
      caseSensitive: false,
    );
    final paidMatch = paidRe.firstMatch(body);
    if (paidMatch != null) {
      return ParsedSms(
        senderName: paidMatch.group(2)!.trim(),
        bank: 'Telebirr',
        amount: _parseAmount(paidMatch.group(1)!),
        type: 'expense',
        note: 'Payment to ${paidMatch.group(2)!.trim()} (Telebirr)',
        date: _parseDate(body) ?? messageDate ?? DateTime.now(),
        rawBody: body,
        categoryId: 'shopping',
      );
    }

    // Generic telebirr with ETB amount
    final genericTelebirrRe = RegExp(
      r'ETB\s+([\d,]+\.?\d*)',
      caseSensitive: false,
    );
    final genericTelebirrMatch = genericTelebirrRe.firstMatch(body);
    if (genericTelebirrMatch != null) {
      final amount = _parseAmount(genericTelebirrMatch.group(1)!);
      if (amount > 0) {
        final isCredit = _isLikelyIncome(body);
        return ParsedSms(
          senderName: 'Telebirr',
          bank: 'Telebirr',
          amount: amount,
          type: isCredit ? 'income' : 'expense',
          note: '${isCredit ? "Received" : "Sent"} via Telebirr',
          date: _parseDate(body) ?? messageDate ?? DateTime.now(),
          rawBody: body,
          categoryId: isCredit ? 'salary' : 'transfer',
        );
      }
    }

    return null;
  }

  // ─── CBE (Commercial Bank of Ethiopia) ────────────────────

  static ParsedSms? _parseCBE(String body, DateTime? messageDate) {
    if (!body.toLowerCase().contains('cbe')) return null;

    // "You have transferred ETB 360.00 to Lebenesh Assefa on ..."
    final transferRe = RegExp(
      r'transferr?ed\s+ETB\s+([\d,]+\.?\d*)\s+to\s+(.+?)\s+on\s+',
      caseSensitive: false,
    );
    final transferMatch = transferRe.firstMatch(body);
    if (transferMatch != null) {
      final recipient = transferMatch.group(2)!.trim();
      return ParsedSms(
        senderName: recipient,
        bank: 'CBE',
        amount: _parseAmount(transferMatch.group(1)!),
        type: 'expense',
        note: 'Transfer to $recipient (CBE)',
        date: _parseDate(body) ?? messageDate ?? DateTime.now(),
        rawBody: body,
        categoryId: 'transfer',
      );
    }

    // "has been Credited with ETB 2,000.00 from Salhdin Asefa, on 13/03/2026"
    final creditRe = RegExp(
      r'Credited\s+with\s+ETB\s+([\d,]+\.?\d*)\s+from\s+(.+?),?\s+on\s+',
      caseSensitive: false,
    );
    final creditMatch = creditRe.firstMatch(body);
    if (creditMatch != null) {
      return ParsedSms(
        senderName: creditMatch.group(2)!.trim(),
        bank: 'CBE',
        amount: _parseAmount(creditMatch.group(1)!),
        type: 'income',
        note: 'From ${creditMatch.group(2)!.trim()} (CBE)',
        date: _parseDate(body) ?? messageDate ?? DateTime.now(),
        rawBody: body,
        categoryId: 'salary',
      );
    }

    // "has been Credited with ETB 2,000.00" (without "from")
    final creditOnlyRe = RegExp(
      r'Credited\s+with\s+ETB\s+([\d,]+\.?\d*)',
      caseSensitive: false,
    );
    final creditOnlyMatch = creditOnlyRe.firstMatch(body);
    if (creditOnlyMatch != null) {
      return ParsedSms(
        senderName: 'CBE',
        bank: 'CBE',
        amount: _parseAmount(creditOnlyMatch.group(1)!),
        type: 'income',
        note: 'Credit (CBE)',
        date: _parseDate(body) ?? messageDate ?? DateTime.now(),
        rawBody: body,
        categoryId: 'salary',
      );
    }

    // "has been Debited with ETB 500.00"
    final debitRe = RegExp(
      r'Debited\s+with\s+ETB\s+([\d,]+\.?\d*)',
      caseSensitive: false,
    );
    final debitMatch = debitRe.firstMatch(body);
    if (debitMatch != null) {
      final toRe = RegExp(r'to\s+(.+?)[\.,\n]', caseSensitive: false);
      final toMatch = toRe.firstMatch(body);
      final recipient = toMatch?.group(1)?.trim() ?? 'Unknown';

      return ParsedSms(
        senderName: recipient,
        bank: 'CBE',
        amount: _parseAmount(debitMatch.group(1)!),
        type: 'expense',
        note: 'Debit${recipient != 'Unknown' ? " to $recipient" : ""} (CBE)',
        date: _parseDate(body) ?? messageDate ?? DateTime.now(),
        rawBody: body,
        categoryId: 'transfer',
      );
    }

    // Generic CBE with ETB amount
    final genericCbeRe = RegExp(
      r'ETB\s+([\d,]+\.?\d*)',
      caseSensitive: false,
    );
    final genericCbeMatch = genericCbeRe.firstMatch(body);
    if (genericCbeMatch != null) {
      final amount = _parseAmount(genericCbeMatch.group(1)!);
      if (amount > 0) {
        final isCredit = _isLikelyIncome(body);
        // Try to extract recipient/sender if present (e.g., "to <name>")
        String party = 'CBE';
        final toMatch = RegExp(r'\bto\s+([A-Za-z][A-Za-z\s\.]+)', caseSensitive: false)
            .firstMatch(body);
        final fromMatch = RegExp(r'\bfrom\s+([A-Za-z][A-Za-z\s\.]+)', caseSensitive: false)
            .firstMatch(body);
        if (!isCredit && toMatch != null) {
          party = toMatch.group(1)!.trim();
        } else if (isCredit && fromMatch != null) {
          party = fromMatch.group(1)!.trim();
        }

        return ParsedSms(
          senderName: party,
          bank: 'CBE',
          amount: amount,
          type: isCredit ? 'income' : 'expense',
          note: '${isCredit ? "Credit" : "Debit"} (CBE)',
          date: _parseDate(body) ?? messageDate ?? DateTime.now(),
          rawBody: body,
          categoryId: isCredit ? 'salary' : 'transfer',
        );
      }
    }

    return null;
  }

  // ─── Helpers ──────────────────────────────────────────────

  static double _parseAmount(String raw) {
    return double.tryParse(raw.replaceAll(',', '')) ?? 0;
  }

  static DateTime? _parseDate(String body) {
    // dd/MM/yyyy HH:mm:ss or dd/MM/yyyy at HH:mm:ss
    final dateTimeRe = RegExp(
      r'(\d{2}/\d{2}/\d{4})\s+(?:at\s+)?(\d{2}:\d{2}:\d{2})',
    );
    final dtMatch = dateTimeRe.firstMatch(body);
    if (dtMatch != null) {
      final dateParts = dtMatch.group(1)!.split('/');
      final timeParts = dtMatch.group(2)!.split(':');
      return DateTime(
        int.parse(dateParts[2]),
        int.parse(dateParts[1]),
        int.parse(dateParts[0]),
        int.parse(timeParts[0]),
        int.parse(timeParts[1]),
        int.parse(timeParts[2]),
      );
    }

    // yyyy-MM-dd
    final isoRe = RegExp(r'(\d{4}-\d{2}-\d{2})');
    final isoMatch = isoRe.firstMatch(body);
    if (isoMatch != null) {
      return DateTime.tryParse(isoMatch.group(1)!);
    }

    // dd-MM-yyyy or dd.MM.yyyy
    final altRe = RegExp(r'(\d{2})[-.](\d{2})[-.](\d{4})');
    final altMatch = altRe.firstMatch(body);
    if (altMatch != null) {
      return DateTime(
        int.parse(altMatch.group(3)!),
        int.parse(altMatch.group(2)!),
        int.parse(altMatch.group(1)!),
      );
    }

    return null;
  }

  /// Keyword analysis to determine if a message is income or expense
  static bool _isLikelyIncome(String body) {
    final lower = body.toLowerCase();
    final incomeWords = [
      'credited', 'received', 'deposited', 'credit', 'incoming',
      'refund', 'cashback', 'reward', 'bonus',
    ];
    final expenseWords = [
      'debited', 'transferred', 'sent', 'paid', 'withdrawn',
      'debit', 'purchase', 'charged', 'payment', 'bought',
    ];

    int incomeScore = 0;
    int expenseScore = 0;

    for (final word in incomeWords) {
      if (lower.contains(word)) incomeScore++;
    }
    for (final word in expenseWords) {
      if (lower.contains(word)) expenseScore++;
    }

    return incomeScore > expenseScore;
  }

  static IconData iconForBank(String bank) {
    switch (bank) {
      case 'Telebirr':
        return Icons.phone_android;
      case 'CBE':
      case 'Awash Bank':
      case 'Dashen Bank':
      case 'Bank of Abyssinia':
      case 'Wegagen Bank':
      case 'Nib Bank':
      case 'Oromia Bank':
      case 'Bank':
        return Icons.account_balance;
      case 'M-Pesa':
        return Icons.phone_android;
      default:
        return Icons.sms;
    }
  }
}
