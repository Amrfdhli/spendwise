import 'package:flutter/material.dart';

import '../currency.dart';
import '../db/app_db.dart';
import '../logic/budget_guard.dart';
import '../models/models.dart';
import '../theme.dart';
import '../widgets/section.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  final db = AppDb.instance;
  bool loading = true;
  List<Goal> goals = [];
  Map<int, double> saved = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final gs = await db.goals();
    final m = <int, double>{};
    for (final g in gs) {
      m[g.id!] = await db.allocatedFor(g.id!);
    }
    setState(() {
      goals = gs;
      saved = m;
      loading = false;
    });
  }

  Future<void> _openAddGoal() async {
    final g = await showModalBottomSheet<Goal>(
      context: context,
      backgroundColor: AppColors.bg,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => const AddGoalSheet(),
    );
    if (g != null) {
      await db.addGoal(g);
      await _load();
    }
  }

  Future<void> _openAllocate(Goal g) async {
    final ctrl = TextEditingController();
    final balance = await BudgetGuard.getBalance();
    final amount = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text('Move money to ${g.name}'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (balance != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text('Main account: ${rm(balance)}',
                  style: const TextStyle(fontSize: 13, color: AppColors.subtext)),
            ),
          TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Amount (RM)', prefixText: 'RM '),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(
                ctx, double.tryParse(ctrl.text.replaceAll(',', ''))),
            child: const Text('Move'),
          ),
        ],
      ),
    );
    if (amount != null && amount > 0) {
      // Block moving more money than the account actually has.
      final balance = await BudgetGuard.getBalance();
      if (balance != null && amount > balance) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              backgroundColor: AppColors.danger,
              content: Text(
                  'Not enough money — your main account only has ${rm(balance)}.')));
        }
        return;
      }
      await db.addAllocation(Allocation(
          goalId: g.id!, amount: amount, createdAt: DateTime.now()));
      // Money set aside leaves the main account.
      if (balance != null) {
        await BudgetGuard.setBalance(balance - amount);
      }
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${rm(amount)} moved to ${g.name} 💪')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      appBar: AppBar(title: const Text('Savings goals')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddGoal,
        icon: const Icon(Icons.add),
        label: const Text('New goal'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Section('Your goals — money set aside'),
          for (final g in goals)
            _GoalCard(
              goal: g,
              saved: saved[g.id] ?? 0,
              onAllocate: () => _openAllocate(g),
            ),
        ],
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  final Goal goal;
  final double saved;
  final VoidCallback onAllocate;

  const _GoalCard({required this.goal, required this.saved, required this.onAllocate});

  @override
  Widget build(BuildContext context) {
    final pct = (saved / goal.targetAmount).clamp(0.0, 1.0);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(goal.name,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ),
            if (goal.isEmergency)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(.15),
                    borderRadius: BorderRadius.circular(20)),
                child: const Text('EMERGENCY',
                    style: TextStyle(fontSize: 10, color: AppColors.primary, fontWeight: FontWeight.bold)),
              ),
          ]),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 10,
              backgroundColor: AppColors.cardAlt,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Text('${rm(saved)} / ${rm(goal.targetAmount)}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const Spacer(),
            Text('${(pct * 100).toStringAsFixed(0)}%',
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onAllocate,
              icon: const Icon(Icons.savings, size: 18),
              label: const Text('Move money aside'),
            ),
          ),
        ]),
      ),
    );
  }
}

class AddGoalSheet extends StatefulWidget {
  const AddGoalSheet({super.key});

  @override
  State<AddGoalSheet> createState() => _AddGoalSheetState();
}

class _AddGoalSheetState extends State<AddGoalSheet> {
  final nameCtrl = TextEditingController();
  final targetCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          left: 16, right: 16, top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('New savings goal', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        TextField(controller: nameCtrl, autofocus: true, decoration: const InputDecoration(labelText: 'Goal name (e.g. New phone, Trip)')),
        const SizedBox(height: 12),
        TextField(
          controller: targetCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Target amount (RM)', prefixText: 'RM '),
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: () {
            final name = nameCtrl.text.trim();
            final target = double.tryParse(targetCtrl.text.replaceAll(',', ''));
            if (name.isEmpty || target == null || target <= 0) return;
            Navigator.pop(context, Goal(name: name, targetAmount: target));
          },
          child: const Text('Create goal'),
        ),
      ]),
    );
  }
}
