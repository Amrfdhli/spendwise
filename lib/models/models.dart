class Expense {
  final int? id;
  final double amount;
  final String category;
  final String note;
  final bool isNeed;
  final String? receiptPath;
  final DateTime createdAt;

  Expense({
    this.id,
    required this.amount,
    required this.category,
    this.note = '',
    required this.isNeed,
    this.receiptPath,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'amount': amount,
        'category': category,
        'note': note,
        'is_need': isNeed ? 1 : 0,
        'receipt_path': receiptPath,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  static Expense fromMap(Map<String, Object?> m) => Expense(
        id: m['id'] as int?,
        amount: m['amount'] as double,
        category: m['category'] as String,
        note: (m['note'] ?? '') as String,
        isNeed: (m['is_need'] as int) == 1,
        receiptPath: m['receipt_path'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
      );
}

class Goal {
  final int? id;
  final String name;
  final double targetAmount;
  final DateTime? targetDate;
  final bool isEmergency;

  Goal({
    this.id,
    required this.name,
    required this.targetAmount,
    this.targetDate,
    this.isEmergency = false,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'target_amount': targetAmount,
        'target_date': targetDate?.millisecondsSinceEpoch,
        'is_emergency': isEmergency ? 1 : 0,
      };

  static Goal fromMap(Map<String, Object?> m) => Goal(
        id: m['id'] as int?,
        name: m['name'] as String,
        targetAmount: m['target_amount'] as double,
        targetDate: m['target_date'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(m['target_date'] as int),
        isEmergency: (m['is_emergency'] as int) == 1,
      );
}

class Allocation {
  final int? id;
  final int goalId;
  final double amount;
  final DateTime createdAt;

  Allocation({this.id, required this.goalId, required this.amount, required this.createdAt});

  Map<String, Object?> toMap() => {
        'id': id,
        'goal_id': goalId,
        'amount': amount,
        'created_at': createdAt.millisecondsSinceEpoch,
      };
}

enum HoldStatus { pending, bought, skipped }

class PurchaseHold {
  final int? id;
  final String item;
  final double amount;
  final DateTime startedAt;
  final DateTime endsAt;
  final HoldStatus status;

  PurchaseHold({
    this.id,
    required this.item,
    required this.amount,
    required this.startedAt,
    required this.endsAt,
    this.status = HoldStatus.pending,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'item': item,
        'amount': amount,
        'started_at': startedAt.millisecondsSinceEpoch,
        'ends_at': endsAt.millisecondsSinceEpoch,
        'status': status.index,
      };

  static PurchaseHold fromMap(Map<String, Object?> m) => PurchaseHold(
        id: m['id'] as int?,
        item: m['item'] as String,
        amount: m['amount'] as double,
        startedAt: DateTime.fromMillisecondsSinceEpoch(m['started_at'] as int),
        endsAt: DateTime.fromMillisecondsSinceEpoch(m['ends_at'] as int),
        status: HoldStatus.values[m['status'] as int],
      );

  Duration remaining(DateTime now) =>
      endsAt.isAfter(now) ? endsAt.difference(now) : Duration.zero;
}
