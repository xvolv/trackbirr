import 'package:sqflite/sqflite.dart' hide Transaction;

import 'database_helper.dart';

class Budget {
  final int? id;
  final String month; // 'yyyy-MM'
  final String? categoryId; // null = total budget
  final double amount;

  const Budget({
    this.id,
    required this.month,
    this.categoryId,
    required this.amount,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'month': month,
        'category_id': categoryId,
        'amount': amount,
      };

  factory Budget.fromMap(Map<String, dynamic> map) => Budget(
        id: map['id'] as int?,
        month: map['month'] as String,
        categoryId: map['category_id'] as String?,
        amount: (map['amount'] as num).toDouble(),
      );
}

class BudgetRepository {
  BudgetRepository._();
  static final BudgetRepository instance = BudgetRepository._();

  Future<Database> get _db => DatabaseHelper.instance.database;

  /// Get or create the total monthly budget for a given month.
  Future<Budget?> getMonthlyBudget(String month) async {
    final db = await _db;
    final rows = await db.query(
      'budgets',
      where: 'month = ? AND category_id IS NULL',
      whereArgs: [month],
    );
    if (rows.isEmpty) return null;
    return Budget.fromMap(rows.first);
  }

  /// Get all category budgets for a given month.
  Future<List<Budget>> getCategoryBudgets(String month) async {
    final db = await _db;
    final rows = await db.query(
      'budgets',
      where: 'month = ? AND category_id IS NOT NULL',
      whereArgs: [month],
    );
    return rows.map(Budget.fromMap).toList();
  }

  /// Set (insert or update) a budget.
  Future<void> setBudget({
    required String month,
    String? categoryId,
    required double amount,
  }) async {
    final db = await _db;
    await db.insert(
      'budgets',
      {
        'month': month,
        'category_id': categoryId,
        'amount': amount,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Delete a budget by id.
  Future<void> delete(int id) async {
    final db = await _db;
    await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  /// Helper: format DateTime to 'yyyy-MM' string.
  static String monthKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}';
  }
}
