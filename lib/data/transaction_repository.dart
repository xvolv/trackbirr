import 'package:sqflite/sqflite.dart' hide Transaction;

import 'database_helper.dart';
import 'models/transaction.dart';

class TransactionRepository {
  TransactionRepository._();
  static final TransactionRepository instance = TransactionRepository._();

  Future<Database> get _db => DatabaseHelper.instance.database;

  /// Insert a new transaction. Returns the row id.
  Future<int> insert(Transaction txn) async {
    final db = await _db;
    return db.insert('transactions', txn.toMap());
  }

  /// Delete a transaction by id.
  Future<int> delete(int id) async {
    final db = await _db;
    return db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  /// Update an existing transaction.
  Future<int> update(Transaction txn) async {
    final db = await _db;
    return db.update(
      'transactions',
      txn.toMap(),
      where: 'id = ?',
      whereArgs: [txn.id],
    );
  }

  /// Get a single transaction by id.
  Future<Transaction?> getById(int id) async {
    final db = await _db;
    final rows = await db.query('transactions', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Transaction.fromMap(rows.first);
  }

  /// Get all transactions, newest first.
  Future<List<Transaction>> getAll() async {
    final db = await _db;
    final rows = await db.query('transactions', orderBy: 'date DESC, id DESC');
    return rows.map(Transaction.fromMap).toList();
  }

  // ─── SMS deduplication ──────────────────────────────────

  /// Generate a fingerprint for an SMS message.
  static String smsHash(String body, DateTime date) {
    // Use body length + date millis + first 100 chars hashCode for uniqueness
    final prefix = body.length > 100 ? body.substring(0, 100) : body;
    return '${date.millisecondsSinceEpoch}_${body.length}_${prefix.hashCode}';
  }

  /// Mark an SMS as imported.
  Future<void> markSmsImported(String hash) async {
    final db = await _db;
    await db.insert(
      'imported_sms',
      {'sms_hash': hash},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// Get all imported SMS hashes.
  Future<Set<String>> getImportedHashes() async {
    final db = await _db;
    final rows = await db.query('imported_sms');
    return rows.map((r) => r['sms_hash'] as String).toSet();
  }

  /// Get transactions within a date range (inclusive).
  Future<List<Transaction>> getByDateRange(DateTime start, DateTime end) async {
    final db = await _db;
    final s = DateTime(start.year, start.month, start.day).toIso8601String();
    final e = DateTime(end.year, end.month, end.day, 23, 59, 59).toIso8601String();
    final rows = await db.query(
      'transactions',
      where: 'date >= ? AND date <= ?',
      whereArgs: [s, e],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(Transaction.fromMap).toList();
  }

  /// Total income in optional date range.
  Future<double> getTotalIncome({DateTime? start, DateTime? end}) async {
    return _getSum('income', start: start, end: end);
  }

  /// Total expenses in optional date range.
  Future<double> getTotalExpense({DateTime? start, DateTime? end}) async {
    return _getSum('expense', start: start, end: end);
  }

  Future<double> _getSum(String type, {DateTime? start, DateTime? end}) async {
    final db = await _db;
    var where = 'type = ?';
    final args = <dynamic>[type];

    if (start != null) {
      where += ' AND date >= ?';
      args.add(DateTime(start.year, start.month, start.day).toIso8601String());
    }
    if (end != null) {
      where += ' AND date <= ?';
      args.add(DateTime(end.year, end.month, end.day, 23, 59, 59).toIso8601String());
    }

    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM transactions WHERE $where',
      args,
    );
    return (result.first['total'] as num).toDouble();
  }

  /// Category totals grouped by category_id for a given type, in date range.
  Future<List<Map<String, dynamic>>> getCategoryTotals({
    String type = 'expense',
    DateTime? start,
    DateTime? end,
  }) async {
    final db = await _db;
    var where = 'type = ?';
    final args = <dynamic>[type];

    if (start != null) {
      where += ' AND date >= ?';
      args.add(DateTime(start.year, start.month, start.day).toIso8601String());
    }
    if (end != null) {
      where += ' AND date <= ?';
      args.add(DateTime(end.year, end.month, end.day, 23, 59, 59).toIso8601String());
    }

    return db.rawQuery(
      '''
      SELECT category_id, SUM(amount) AS total, COUNT(*) AS count
      FROM transactions
      WHERE $where
      GROUP BY category_id
      ORDER BY total DESC
      ''',
      args,
    );
  }

  /// Daily expense totals for the last 7 days.
  Future<Map<DateTime, double>> getDailyTotals(DateTime start, DateTime end) async {
    final db = await _db;
    final s = DateTime(start.year, start.month, start.day).toIso8601String();
    final e = DateTime(end.year, end.month, end.day, 23, 59, 59).toIso8601String();

    final rows = await db.rawQuery(
      '''
      SELECT SUBSTR(date, 1, 10) AS day, SUM(amount) AS total
      FROM transactions
      WHERE type = 'expense' AND date >= ? AND date <= ?
      GROUP BY day
      ORDER BY day ASC
      ''',
      [s, e],
    );

    final map = <DateTime, double>{};
    for (final row in rows) {
      final day = DateTime.parse(row['day'] as String);
      map[day] = (row['total'] as num).toDouble();
    }
    return map;
  }

  /// Weekly expense totals for a given month.
  Future<List<double>> getWeeklyTotals(int year, int month) async {
    final firstDay = DateTime(year, month, 1);
    final lastDay = DateTime(year, month + 1, 0);

    final db = await _db;
    final s = firstDay.toIso8601String();
    final e = DateTime(lastDay.year, lastDay.month, lastDay.day, 23, 59, 59).toIso8601String();

    final rows = await db.rawQuery(
      '''
      SELECT date, amount FROM transactions
      WHERE type = 'expense' AND date >= ? AND date <= ?
      ORDER BY date ASC
      ''',
      [s, e],
    );

    // Split into up to 4 weeks
    final weeks = <double>[0, 0, 0, 0];
    for (final row in rows) {
      final d = DateTime.parse(row['date'] as String);
      final weekIndex = ((d.day - 1) / 7).floor().clamp(0, 3);
      weeks[weekIndex] += (row['amount'] as num).toDouble();
    }
    return weeks;
  }

  /// Count all transactions.
  Future<int> count() async {
    final db = await _db;
    final result = await db.rawQuery('SELECT COUNT(*) AS c FROM transactions');
    return (result.first['c'] as int);
  }
}
