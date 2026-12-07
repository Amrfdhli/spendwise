import 'dart:async';

import 'package:flutter/material.dart';

import '../currency.dart';
import '../db/app_db.dart';
import '../logic/budget_guard.dart';
import '../logic/notifier.dart';
import '../models/models.dart';
import '../theme.dart';
import '../widgets/section.dart';

class BrakeScreen extends StatefulWidget {
  const BrakeScreen({super.key});

  @override
  State<BrakeScreen> createState() => _BrakeScreenState();
}

class _BrakeScreenState extends State<BrakeScreen> {
  final db = AppDb.instance;
  Timer? _tick;
  List<PurchaseHold> holds = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
    _checkExpired();
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final h = await db.holds();
    setState(() {
      holds = h;
      loading = false;
    });
    await _checkExpired();
  }

  Future<void> _checkExpired() async {
    final now = DateTime.now();
    for (final h in holds) {
      if (h.status == HoldStatus.pending && h.endsAt.isBefore(now)) {
        await Notifier.instance.holdExpired(h.item, h.amount);
      }
    }
  }

  Future<void> _openHoldSheet() async {
    final h = await showModalBottomSheet<PurchaseHold>(
      context: context,
      backgroundColor: AppColors.bg,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => const HoldSheet(),
    );
    if (h != null) {
      await db.addHold(h);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                'Hold started on "${h.item}" for 24 hours. If you still want it tomorrow, it is yours.')));
      }
    }
  }

  Future<void> _resolve(PurchaseHold h, HoldStatus status) async {
    await db.setHoldStatus(h.id!, status);
    if (status == HoldStatus.skipped) {
      // Money not spent goes straight to the emergency fund: record it as an
      // allocation and deduct it from the main account balance.
      final gs = await db.goals();
      final emergency = gs.where((g) => g.isEmergency).firstOrNull;
      if (emergency?.id != null) {
        await db.addAllocation(Allocation(
            goalId: emergency!.id!,
            amount: h.amount,
            createdAt: DateTime.now()));
      }
      final balance = await BudgetGuard.getBalance();
      if (balance != null) {
        await BudgetGuard.setBalance(balance - h.amount);
      }
    }
    await _load();
    if (!mounted) return;
    final msg = status == HoldStatus.skipped
        ? 'Nice! ${rm(h.amount)} skipped and auto-moved to your Emergency Fund. 🎉'
        : 'OK — you waited 24h and still want it. Log it as an expense so it shows in your leaks.';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    final now = DateTime.now();
    final pending = holds.where((h) => h.status == HoldStatus.pending).toList();
    final decided = holds.where((h) => h.status != HoldStatus.pending).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Impulse brake')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openHoldSheet,
        icon: const Icon(Icons.pause_circle),
        label: const Text('Hold my purchase'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: AppColors.cardAlt,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                const Icon(Icons.psychology_alt, color: AppColors.warn, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Want something you don\'t need? Put it on a 24-hour hold. '
                    'Most impulse urges die overnight.',
                    style: TextStyle(color: AppColors.subtext, height: 1.4),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          if (pending.isNotEmpty) ...[
            const Section('On hold right now'),
            for (final h in pending)
              _PendingCard(hold: h, now: now, onResolve: _resolve),
          ],
          if (decided.isNotEmpty) ...[
            const Section('History'),
            for (final h in decided.take(20)) _DecidedTile(hold: h),
          ],
          if (holds.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: Text('No holds yet.\nTap "Hold my purchase" before your next want.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.subtext)),
              ),
            ),
        ],
      ),
    );
  }
}

class _PendingCard extends StatelessWidget {
  final PurchaseHold hold;
  final DateTime now;
  final Future<void> Function(PurchaseHold, HoldStatus) onResolve;

  const _PendingCard({required this.hold, required this.now, required this.onResolve});

  @override
  Widget build(BuildContext context) {
    final remaining = hold.remaining(now);
    final hours = remaining.inHours;
    final mins = remaining.inMinutes % 60;
    final secs = remaining.inSeconds % 60;
    final expired = remaining == Duration.zero;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: expired ? AppColors.card : AppColors.cardAlt,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(hold.item,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ),
            Text(rm(hold.amount),
                style: const TextStyle(color: AppColors.warn, fontWeight: FontWeight.bold, fontSize: 16)),
          ]),
          const SizedBox(height: 8),
          expired
              ? Text('Cooldown finished — do you still want it?',
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600))
              : Text(
                  'Cooldown: ${hours}h ${mins.toString().padLeft(2, '0')}m ${secs.toString().padLeft(2, '0')}s\n'
                  'That is ${rm(hold.amount)} toward your emergency fund.',
                  style: const TextStyle(color: AppColors.subtext, height: 1.5)),
          if (expired) const SizedBox(height: 12),
          if (expired)
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
                  onPressed: () => onResolve(hold, HoldStatus.bought),
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Still want it'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.black),
                  onPressed: () => onResolve(hold, HoldStatus.skipped),
                  icon: const Icon(Icons.emoji_events, size: 18),
                  label: const Text('Glad I skipped'),
                ),
              ),
            ]),
        ]),
      ),
    );
  }
}

class _DecidedTile extends StatelessWidget {
  final PurchaseHold hold;
  const _DecidedTile({required this.hold});

  @override
  Widget build(BuildContext context) {
    final skipped = hold.status == HoldStatus.skipped;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
      leading: Icon(
        skipped ? Icons.emoji_events : Icons.shopping_bag,
        color: skipped ? AppColors.primary : AppColors.subtext,
      ),
      title: Text(hold.item),
      subtitle: Text(
          '${hold.startedAt.day}/${hold.startedAt.month} · ${skipped ? "skipped — money saved" : "bought after hold"}',
          style: const TextStyle(fontSize: 12, color: AppColors.subtext)),
      trailing: Text(skipped ? '+${rm(hold.amount)} saved' : rm(hold.amount),
          style: TextStyle(
              color: skipped ? AppColors.primary : AppColors.subtext,
              fontWeight: FontWeight.bold)),
    );
  }
}

class HoldSheet extends StatefulWidget {
  const HoldSheet({super.key});

  @override
  State<HoldSheet> createState() => _HoldSheetState();
}

class _HoldSheetState extends State<HoldSheet> {
  final itemCtrl = TextEditingController();
  final amountCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          left: 16, right: 16, top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Hold my purchase', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text('24-hour cooldown. Decide tomorrow, not now.',
            style: TextStyle(color: AppColors.subtext, fontSize: 13)),
        const SizedBox(height: 16),
        TextField(controller: itemCtrl, autofocus: true,
            decoration: const InputDecoration(labelText: 'What do you want to buy?')),
        const SizedBox(height: 12),
        TextField(
          controller: amountCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Price (RM)', prefixText: 'RM '),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          icon: const Icon(Icons.pause_circle),
          onPressed: () {
            final item = itemCtrl.text.trim();
            final amount = double.tryParse(amountCtrl.text.replaceAll(',', ''));
            if (item.isEmpty || amount == null || amount <= 0) return;
            final now = DateTime.now();
            Navigator.pop(context, PurchaseHold(
              item: item,
              amount: amount,
              startedAt: now,
              endsAt: now.add(const Duration(hours: 24)),
            ));
          },
          label: const Text('Start 24h hold'),
        ),
      ]),
    );
  }
}
