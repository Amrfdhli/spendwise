import 'dart:async';

import 'package:flutter/material.dart';

import '../currency.dart';
import '../db/app_db.dart';
import '../logic/budget_guard.dart';
import '../logic/coach.dart';
import '../models/models.dart';
import '../theme.dart';
import '../widgets/section.dart';

class HomeScreen extends StatefulWidget {
  final void Function(int index)? onNavigate;
  const HomeScreen({super.key, this.onNavigate});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final db = AppDb.instance;
  Timer? _tick;
  double weekSpent = 0;
  double todaySpent = 0;
  double totalSaved = 0;
  List<Goal> goals = [];
  Map<int, double> saved = {};
  List<PurchaseHold> pending = [];
  List<Insight> insights = [];
  double? dailyBudget;
  double? balance;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    _startupBudgetCheck();
    _tick = Timer.periodic(const Duration(seconds: 5), (_) => _load());
  }

  Future<void> _startupBudgetCheck() async {
    final now = DateTime.now();
    final spent = await db.spentSince(DateTime(now.year, now.month, now.day));
    await BudgetGuard.checkAndAlert(spent);
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final now = DateTime.now();
    final dayStart = DateTime(now.year, now.month, now.day);
    final weekStart = now.subtract(const Duration(days: 7));
    final gs = await db.goals();
    final m = <int, double>{};
    for (final g in gs) {
      m[g.id!] = await db.allocatedFor(g.id!);
    }
    final h = await db.holds(status: HoldStatus.pending);
    final ins = await Coach(db).weeklyInsights();
    final today = await db.spentSince(dayStart);
    final week = await db.spentSince(weekStart);
    final total = await db.totalAllocated();
    final budget = await BudgetGuard.getBudget();
    final bal = await BudgetGuard.getBalance();
    if (!mounted) return;
    setState(() {
      todaySpent = today;
      weekSpent = week;
      totalSaved = total;
      dailyBudget = budget;
      balance = bal;
      goals = gs;
      saved = m;
      pending = h;
      insights = ins.take(2).toList();
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _balanceCard(),
          const SizedBox(height: 16),
          _summaryCards(),
          _budgetCard(),
          if (pending.isNotEmpty) ...[
            const Section('Impulse brake — cooling down'),
            for (final h in pending) _HoldMini(hold: h, onNavigate: widget.onNavigate),
            const SizedBox(height: 16),
          ],
          const Section('Savings goals'),
          for (final g in goals)
            _GoalMini(goal: g, saved: saved[g.id] ?? 0),
          const SizedBox(height: 16),
          Section('Coach says'),
          for (final i in insights)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const Icon(Icons.insights, color: AppColors.primary),
                title: Text(i.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text(i.body, maxLines: 3, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.subtext)),
              ),
            ),
        ],
      ),
    );
  }

  /// Main account balance card — manual entry, decreases with each expense.
  Widget _balanceCard() {
    final hasBalance = balance != null;
    final low = hasBalance && balance! < 100;
    final negative = hasBalance && balance! < 0;
    return Card(
      color: negative
          ? const Color(0xFF3A1E24)
          : hasBalance
              ? AppColors.card
              : AppColors.cardAlt,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _editBalance,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.cardAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.account_balance_wallet,
                  color: negative ? AppColors.danger : AppColors.primary, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Main account',
                    style: const TextStyle(fontSize: 12, color: AppColors.subtext)),
                const SizedBox(height: 2),
                Text(
                  hasBalance ? rm(balance!) : 'Tap to enter your balance',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: hasBalance
                        ? (negative ? AppColors.danger : (low ? AppColors.warn : AppColors.text))
                        : AppColors.subtext,
                  ),
                ),
              ]),
            ),
            Icon(Icons.edit, size: 18, color: AppColors.subtext),
          ]),
        ),
      ),
    );
  }

  Future<void> _editBalance() async {
    final ctrl =
        TextEditingController(text: balance != null ? balance!.toStringAsFixed(2) : '');
    final value = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Main account balance'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
              labelText: 'How much money you have now (RM)', prefixText: 'RM '),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 0.0),
            child: const Text('Clear'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(ctx, double.tryParse(ctrl.text.replaceAll(',', ''))),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (value != null) {
      await BudgetGuard.setBalance(value);
      await _load();
    }
  }

  /// Daily budget card: progress toward today's limit, tap to change it.
  Widget _budgetCard() {
    final hasBudget = dailyBudget != null && dailyBudget! > 0;
    final pct = hasBudget ? (todaySpent / dailyBudget!).clamp(0.0, 1.0) : 0.0;
    final over = hasBudget && todaySpent >= dailyBudget!;
    final near = hasBudget && !over && todaySpent >= dailyBudget! * 0.8;
    return Card(
      color: over ? const Color(0xFF3A1E24) : (near ? const Color(0xFF3A3222) : AppColors.card),
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _editBudget,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(
                hasBudget
                    ? (over ? Icons.warning_amber_rounded : Icons.speed)
                    : Icons.add_alert,
                color: over ? AppColors.danger : (near ? AppColors.warn : AppColors.primary),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                over
                    ? 'Daily budget exceeded!'
                    : near
                        ? 'Close to daily limit'
                        : hasBudget
                            ? 'Today\'s budget'
                            : 'Set a daily budget',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const Spacer(),
              if (hasBudget)
                Text('${rm(todaySpent)} / ${rm(dailyBudget!)}',
                    style: const TextStyle(fontSize: 13, color: AppColors.subtext)),
            ]),
            const SizedBox(height: 12),
            if (hasBudget) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 10,
                  backgroundColor: AppColors.cardAlt,
                  color: over ? AppColors.danger : (near ? AppColors.warn : AppColors.primary),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                over
                    ? 'Spent ${rm(todaySpent - dailyBudget!)} over your limit. The brake is your friend today.'
                    : near
                        ? 'Only ${rm(dailyBudget! - todaySpent)} left today — think before you buy.'
                        : '${rm(dailyBudget! - todaySpent)} left today. You\'re in control. 👍',
                style: const TextStyle(fontSize: 12, color: AppColors.subtext),
              ),
            ] else
              const Text(
                'Tap to set a daily limit. SpendWise will warn you at 80% and when you exceed it — no surprise end-of-month regrets.',
                style: TextStyle(fontSize: 12, color: AppColors.subtext, height: 1.4),
              ),
          ]),
        ),
      ),
    );
  }

  Future<void> _editBudget() async {
    final ctrl = TextEditingController(
        text: dailyBudget != null && dailyBudget! > 0
            ? dailyBudget!.toStringAsFixed(0)
            : '');
    final value = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Daily spending budget'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
              labelText: 'Limit per day (RM)', prefixText: 'RM '),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 0.0),
            child: const Text('Remove limit'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(ctx, double.tryParse(ctrl.text.replaceAll(',', ''))),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (value != null) {
      await BudgetGuard.setBudget(value);
      await BudgetGuard.checkAndAlert(todaySpent);
      await _load();
    }
  }

  Widget _summaryCards() {
    Widget card(String label, String value, Color color, IconData icon) => Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(height: 8),
                Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
                Text(label, style: const TextStyle(fontSize: 11, color: AppColors.subtext)),
              ]),
            ),
          ),
        );
    return Row(children: [
      card('Spent today', rm(todaySpent), AppColors.warn, Icons.today),
      const SizedBox(width: 10),
      card('Last 7 days', rm(weekSpent), AppColors.danger, Icons.trending_up),
      const SizedBox(width: 10),
      card('Saved aside', rm(totalSaved), AppColors.primary, Icons.savings),
    ]);
  }
}

class _HoldMini extends StatelessWidget {
  final PurchaseHold hold;
  final void Function(int)? onNavigate;
  const _HoldMini({required this.hold, this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final remaining = hold.remaining(DateTime.now());
    final expired = remaining == Duration.zero;
    return Card(
      color: AppColors.cardAlt,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(expired ? Icons.notifications_active : Icons.hourglass_top,
            color: expired ? AppColors.primary : AppColors.warn),
        title: Text('${hold.item} · ${rm(hold.amount)}',
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
            expired ? 'Cooldown finished — decide now' : '${remaining.inHours}h ${(remaining.inMinutes % 60)}m left',
            style: const TextStyle(color: AppColors.subtext)),
        onTap: () => onNavigate?.call(2),      ),
    );
  }
}

class _GoalMini extends StatelessWidget {
  final Goal goal;
  final double saved;
  const _GoalMini({required this.goal, required this.saved});

  @override
  Widget build(BuildContext context) {
    final pct = (saved / goal.targetAmount).clamp(0.0, 1.0);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(goal.name, style: const TextStyle(fontWeight: FontWeight.w600))),
            Text('${(pct * 100).toStringAsFixed(0)}%',
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
                value: pct, minHeight: 8, backgroundColor: AppColors.cardAlt, color: AppColors.primary),
          ),
          const SizedBox(height: 6),
          Text('${rm(saved)} of ${rm(goal.targetAmount)}',
              style: const TextStyle(fontSize: 12, color: AppColors.subtext)),
        ]),
      ),
    );
  }
}
