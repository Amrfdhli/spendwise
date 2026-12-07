import 'package:flutter/material.dart';

import '../db/holder.dart';
import '../logic/coach.dart';
import '../theme.dart';

class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key});

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  late Future<List<Insight>> _future;

  @override
  void initState() {
    super.initState();
    _future = Coach(AppDbHolder.db).weeklyInsights();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Coach')),
      body: FutureBuilder<List<Insight>>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final insights = snap.data!;
          return RefreshIndicator(
            onRefresh: () async {
              setState(() => _future = Coach(AppDbHolder.db).weeklyInsights());
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final i in insights)
                  Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(i.title,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold,
                                color: AppColors.primary)),
                        const SizedBox(height: 8),
                        Text(i.body, style: const TextStyle(height: 1.5)),
                        if (i.action != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                                color: AppColors.cardAlt,
                                borderRadius: BorderRadius.circular(10)),
                            child: Row(children: [
                              const Icon(Icons.tips_and_updates,
                                  size: 18, color: AppColors.warn),
                              const SizedBox(width: 8),
                              Expanded(
                                  child: Text(i.action!,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600, fontSize: 13))),
                            ]),
                          ),
                        ],
                      ]),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
