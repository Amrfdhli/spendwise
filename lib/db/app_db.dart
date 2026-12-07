import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/models.dart';

class AppDb {
  static final AppDb instance = AppDb._();
  AppDb._();

  Database? _db;

  Future<Database> get db async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    final database = await openDatabase(
      join(dir, 'spendwise.db'),
      version: 2,
      onUpgrade: (d, oldV, newV) async {
        if (oldV < 2) {
          await d.execute(
              'ALTER TABLE expenses ADD COLUMN receipt_path TEXT');
        }
      },
      onCreate: (d, v) async {
        await d.execute('''
          CREATE TABLE expenses(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            amount REAL NOT NULL,
            category TEXT NOT NULL,
            note TEXT NOT NULL DEFAULT '',
            is_need INTEGER NOT NULL DEFAULT 0,
            receipt_path TEXT,
            created_at INTEGER NOT NULL
          )''');
        await d.execute('''
          CREATE TABLE goals(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            target_amount REAL NOT NULL,
            target_date INTEGER,
            is_emergency INTEGER NOT NULL DEFAULT 0
          )''');
        await d.execute('''
          CREATE TABLE allocations(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            goal_id INTEGER NOT NULL,
            amount REAL NOT NULL,
            created_at INTEGER NOT NULL
          )''');
        await d.execute('''
          CREATE TABLE holds(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            item TEXT NOT NULL,
            amount REAL NOT NULL,
            started_at INTEGER NOT NULL,
            ends_at INTEGER NOT NULL,
            status INTEGER NOT NULL DEFAULT 0
          )''');
        // Default emergency fund goal.
        await d.insert('goals', {
          'name': 'Emergency Fund',
          'target_amount': 2000.0,
          'target_date': null,
          'is_emergency': 1,
        });
      },
    );
    return database;
  }

  // ---- Expenses ----
  Future<int> addExpense(Expense e) async =>
      (await db).insert('expenses', e.toMap());

  Future<List<Expense>> recentExpenses({int limitDays = 30}) async {
    final since = DateTime.now()
        .subtract(Duration(days: limitDays))
        .millisecondsSinceEpoch;
    final rows = await (await db).query('expenses',
        where: 'created_at >= ?', whereArgs: [since], orderBy: 'created_at DESC');
    return rows.map(Expense.fromMap).toList();
  }

  Future<double> spentSince(DateTime since) async {
    final r = await (await db).rawQuery(
        'SELECT COALESCE(SUM(amount),0) AS s FROM expenses WHERE created_at >= ?',
        [since.millisecondsSinceEpoch]);
    return (r.first['s'] as num?)?.toDouble() ?? 0;
  }

  Future<Map<String, double>> categoryTotalsSince(DateTime since) async {
    final rows = await (await db).rawQuery(
        'SELECT category, SUM(amount) AS s FROM expenses WHERE created_at >= ? GROUP BY category ORDER BY s DESC',
        [since.millisecondsSinceEpoch]);
    return {
      for (final r in rows) r['category'] as String: (r['s'] as num).toDouble(),
    };
  }

  // ---- Goals ----
  Future<List<Goal>> goals() async {
    final rows = await (await db).query('goals', orderBy: 'is_emergency DESC, id');
    return rows.map(Goal.fromMap).toList();
  }

  Future<int> addGoal(Goal g) async => (await db).insert('goals', g.toMap());

  Future<int> addAllocation(Allocation a) async {
    final id = await (await db).insert('allocations', a.toMap());
    await (await db).rawQuery(
        'UPDATE goals SET target_amount = target_amount WHERE id = ?',
        [a.goalId]);
    return id;
  }

  Future<double> allocatedFor(int goalId) async {
    final r = await (await db).rawQuery(
        'SELECT COALESCE(SUM(amount),0) AS s FROM allocations WHERE goal_id = ?',
        [goalId]);
    return (r.first['s'] as num?)?.toDouble() ?? 0;
  }

  Future<double> totalAllocated() async {
    final r = await (await db).rawQuery('SELECT COALESCE(SUM(amount),0) AS s FROM allocations');
    return (r.first['s'] as num?)?.toDouble() ?? 0;
  }

  Future<double> allocatedSince(DateTime since) async {
    final r = await (await db).rawQuery(
        'SELECT COALESCE(SUM(amount),0) AS s FROM allocations WHERE created_at >= ?',
        [since.millisecondsSinceEpoch]);
    return (r.first['s'] as num?)?.toDouble() ?? 0;
  }

  // ---- Holds ----
  Future<int> addHold(PurchaseHold h) async => (await db).insert('holds', h.toMap());

  Future<List<PurchaseHold>> holds({HoldStatus? status}) async {
    final rows = await (await db).query('holds',
        where: status == null ? null : 'status = ?',
        whereArgs: status == null ? null : [status.index],
        orderBy: 'started_at DESC');
    return rows.map(PurchaseHold.fromMap).toList();
  }

  Future<void> setHoldStatus(int id, HoldStatus s) async {
    await (await db).update('holds', {'status': s.index},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<double> skippedTotalSince(DateTime since) async {
    final r = await (await db).rawQuery(
        'SELECT COALESCE(SUM(amount),0) AS s FROM holds WHERE status = ? AND started_at >= ?',
        [HoldStatus.skipped.index, since.millisecondsSinceEpoch]);
    return (r.first['s'] as num?)?.toDouble() ?? 0;
  }

  Future<int> skippedCountSince(DateTime since) async {
    final r = await (await db).rawQuery(
        'SELECT COUNT(*) AS c FROM holds WHERE status = ? AND started_at >= ?',
        [HoldStatus.skipped.index, since.millisecondsSinceEpoch]);
    return (r.first['c'] as num?)?.toInt() ?? 0;
  }

  // ---- Demo seeding ----
  Future<void> seedDemoData() async {
    final now = DateTime.now();
    final rnd = DateTime.now().millisecondsSinceEpoch;
    final categories = ['Shopee/TikTok', 'Food', 'Games', 'Snacks', 'Transport'];
    for (var d = 0; d < 21; d++) {
      final day = now.subtract(Duration(days: d));
      final n = (rnd + d) % 3 + 1;
      for (var i = 0; i < n; i++) {
        final cat = categories[(rnd + d * 7 + i * 3) % categories.length];
        final amount = 5.0 + ((rnd + d * 13 + i * 29) % 45).toDouble();
        await addExpense(Expense(
          amount: amount,
          category: cat,
          note: '',
          isNeed: cat == 'Transport',
          createdAt: day.subtract(Duration(hours: i * 3)),
        ));
      }
    }
    final goal = (await goals()).firstWhere((g) => g.isEmergency);
    for (var w = 1; w <= 4; w++) {
      await (await db).insert('allocations', Allocation(
        goalId: goal.id!,
        amount: 50,
        createdAt: now.subtract(Duration(days: 7 * w)),
      ).toMap());
    }
  }
}
