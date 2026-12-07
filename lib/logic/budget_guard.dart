import 'package:shared_preferences/shared_preferences.dart';

import 'notifier.dart';

/// Daily budget + alert logic.
class BudgetGuard {
  static const _key = 'daily_budget';
  static const _balanceKey = 'account_balance';

  static Future<double?> getBudget() async {
    final p = await SharedPreferences.getInstance();
    final v = p.getDouble(_key);
    return v;
  }

  static Future<void> setBudget(double value) async {
    final p = await SharedPreferences.getInstance();
    await p.setDouble(_key, value);
  }

  /// Main account balance, entered manually by the user.
  static Future<double?> getBalance() async {
    final p = await SharedPreferences.getInstance();
    return p.getDouble(_balanceKey);
  }

  static Future<void> setBalance(double value) async {
    final p = await SharedPreferences.getInstance();
    await p.setDouble(_balanceKey, value);
  }

  /// Decreases the stored balance when an expense is logged.
  /// Balance can go negative — that's a useful signal too.
  static Future<void> applyExpense(double amount) async {
    final current = await getBalance();
    if (current == null) return; // no balance set yet
    await setBalance(current - amount);
  }

  /// Checks today's spend against the budget and fires a popup notification
  /// when the user crosses 80% or 100%. Called on app start and after each
  /// logged expense. Keeps an in-session flag so the alert fires once per
  /// threshold per day, not on every action.
  static Future<void> checkAndAlert(double spentToday) async {
    final budget = await getBudget();
    if (budget == null || budget <= 0) return;

    final p = await SharedPreferences.getInstance();
    final today = DateTime.now();
    final dayKey =
        '${today.year}-${today.month}-${today.day}';
    final alerted80 = p.getBool('${dayKey}_a80') ?? false;
    final alerted100 = p.getBool('${dayKey}_a100') ?? false;

    if (spentToday >= budget && !alerted100) {
      await Notifier.instance.budgetAlert(spentToday: spentToday, budget: budget);
      await p.setBool('${dayKey}_a100', true);
    } else if (spentToday >= budget * 0.8 && !alerted80) {
      await Notifier.instance.budgetAlert(spentToday: spentToday, budget: budget);
      await p.setBool('${dayKey}_a80', true);
    }
  }
}
