import 'package:sqflite/sqflite.dart' hide Transaction;

import 'database_helper.dart';

class IncomePlan {
  final int? id;
  final String month; // 'yyyy-MM'
  final String categoryId;
  final double expectedAmount;
  final String note;

  const IncomePlan({
    this.id,
    required this.month,
    required this.categoryId,
    required this.expectedAmount,
    this.note = '',
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'month': month,
        'category_id': categoryId,
        'expected_amount': expectedAmount,
        'note': note,
      };

  factory IncomePlan.fromMap(Map<String, dynamic> map) => IncomePlan(
        id: map['id'] as int?,
        month: map['month'] as String,
        categoryId: map['category_id'] as String,
        expectedAmount: (map['expected_amount'] as num).toDouble(),
        note: (map['note'] as String?) ?? '',
      );
}

class IncomePlanRepository {
  IncomePlanRepository._();
  static final IncomePlanRepository instance = IncomePlanRepository._();

  Future<Database> get _db => DatabaseHelper.instance.database;

  /// Get all income plans for a given month.
  Future<List<IncomePlan>> getPlans(String month) async {
    final db = await _db;
    final rows = await db.query(
      'income_plans',
      where: 'month = ?',
      whereArgs: [month],
      orderBy: 'expected_amount DESC',
    );
    return rows.map(IncomePlan.fromMap).toList();
  }

  /// Get total expected income for a month.
  Future<double> getTotalExpected(String month) async {
    final db = await _db;
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(expected_amount), 0) as total FROM income_plans WHERE month = ?',
      [month],
    );
    return (result.first['total'] as num).toDouble();
  }

  /// Set (insert or update) a plan.
  Future<void> setPlan({
    required String month,
    required String categoryId,
    required double expectedAmount,
    String note = '',
  }) async {
    final db = await _db;
    await db.insert(
      'income_plans',
      {
        'month': month,
        'category_id': categoryId,
        'expected_amount': expectedAmount,
        'note': note,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Delete a plan by id.
  Future<void> delete(int id) async {
    final db = await _db;
    await db.delete('income_plans', where: 'id = ?', whereArgs: [id]);
  }

  /// Helper: format DateTime to 'yyyy-MM'.
  static String monthKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}';
  }
}
