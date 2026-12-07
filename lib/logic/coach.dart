import 'dart:math';

import '../db/app_db.dart';
import '../currency.dart';

class Insight {
  final String title;
  final String body;
  final String? action;
  const Insight(this.title, this.body, {this.action});
}

class Coach {
  final AppDb db;
  Coach(this.db);

  Future<List<Insight>> weeklyInsights() async {
    final now = DateTime.now();
    final weekStart = now.subtract(const Duration(days: 7));
    final twoWeekStart = now.subtract(const Duration(days: 14));
    final insights = <Insight>[];

    final cats = await db.categoryTotalsSince(weekStart);
    final spentWeek = cats.values.fold(0.0, (a, b) => a + b);

    // Biggest leak
    if (cats.isNotEmpty) {
      final top = cats.entries.first;
      if (top.value >= 20) {
        final share = (top.value / max(spentWeek, 0.01) * 100).toStringAsFixed(0);
        insights.add(Insight(
          'Biggest leak: ${top.key}',
          'You spent ${rm(top.value)} on ${top.key} this week — $share% of everything. Cutting it in half frees ${rm(top.value / 2)} for your emergency fund.',
          action: 'Skip 2 ${top.key} purchases next week',
        ));
      }
    }

    // Trend vs last week
    final lastWeek = await db.spentSince(twoWeekStart);
    final lastWeekOnly = lastWeek - spentWeek;
    if (lastWeekOnly > 0) {
      if (spentWeek > lastWeekOnly * 1.2) {
        final pct = ((spentWeek / lastWeekOnly - 1) * 100).toStringAsFixed(0);
        insights.add(Insight(
          'Spending is rising',
          'This week you spent ${rm(spentWeek)} — $pct% more than the week before (${rm(lastWeekOnly)}). The impulse brake is your friend right now.',
        ));
      } else if (spentWeek < lastWeekOnly * 0.8) {
        insights.add(Insight(
          'Great trend!',
          'You spent ${rm(spentWeek)} this week, down from ${rm(lastWeekOnly)} last week. Keep putting the difference into savings.',
        ));
      }
    }

    // Impulse wins
    final skippedCount = await db.skippedCountSince(weekStart);
    final skippedTotal = await db.skippedTotalSince(weekStart);
    if (skippedCount > 0) {
      insights.add(Insight(
        'Impulse wins',
        'You resisted $skippedCount impulse purchase${skippedCount == 1 ? '' : 's'} this week = ${rm(skippedTotal)} you still have in your pocket.',
      ));
    }

    // Goal pace
    final goals = await db.goals();
    if (goals.isNotEmpty) {
      final g = goals.firstWhere((x) => x.isEmergency, orElse: () => goals.first);
      final saved = await db.allocatedFor(g.id!);
      final monthly = await db.allocatedSince(now.subtract(const Duration(days: 30)));
      final pct = (saved / max(g.targetAmount, 0.01) * 100).toStringAsFixed(0);
      if (monthly > 0) {
        final monthsLeft = ((g.targetAmount - saved) / monthly).ceil();
        final eta = now.add(Duration(days: 30 * max(monthsLeft, 0)));
        final etaStr = '${eta.day}/${eta.month}/${eta.year}';
        insights.add(Insight(
          '${g.name}: $pct% there',
          'You have ${rm(saved)} of ${rm(g.targetAmount)}. At ${rm(monthly)}/month you will hit your goal around $etaStr.',
        ));
      } else {
        insights.add(Insight(
          '${g.name}: $pct% there',
          'You have ${rm(saved)} of ${rm(g.targetAmount)}. Move money aside weekly — even RM20 builds the habit.',
        ));
      }
    }

    if (insights.isEmpty) {
      insights.add(const Insight(
        'Welcome to SpendWise',
        'Log a few expenses and try the impulse brake — after a week you will get real insights here.',
      ));
    }
    return insights;
  }
}
