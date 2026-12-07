import 'dart:io';

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import '../currency.dart';
import '../db/app_db.dart';
import '../logic/budget_guard.dart';
import '../models/models.dart';
import '../theme.dart';
import '../widgets/section.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final db = AppDb.instance;
  List<Expense> expenses = [];
  Map<String, double> cats = {};
  bool loading = true;

  static const categories = [
    'Food', 'Shopee/TikTok', 'Games', 'Snacks', 'Transport', 'Bills', 'Other'
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final e = await db.recentExpenses();
    final c = await db.categoryTotalsSince(
        DateTime.now().subtract(const Duration(days: 30)));
    setState(() {
      expenses = e;
      cats = c;
      loading = false;
    });
  }

  Future<void> _openAdd() async {
    final created = await showModalBottomSheet<Expense>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bg,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => const AddExpenseSheet(),
    );
    if (created != null) {
      await db.addExpense(created);
      await BudgetGuard.applyExpense(created.amount);
      final spentToday = await db.spentSince(
          DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day));
      await BudgetGuard.checkAndAlert(spentToday);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      appBar: AppBar(title: const Text('Expenses')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAdd,
        icon: const Icon(Icons.add),
        label: const Text('Log expense'),
      ),
      body: expenses.isEmpty
          ? const Center(child: Text('No expenses yet.\nTap "Log expense" to start.',
              textAlign: TextAlign.center, style: TextStyle(color: AppColors.subtext)))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Section('Where your money leaks (30 days)'),
                _CategoryChart(cats),
                const SizedBox(height: 16),
                const Section('Recent'),
                ...expenses.take(50).map(_ExpenseTile.new),
              ],
            ),
    );
  }
}

class _CategoryChart extends StatelessWidget {
  final Map<String, double> cats;
  const _CategoryChart(this.cats);

  static const palette = [
    Color(0xFF00C896), Color(0xFFFFB020), Color(0xFFFF5C5C),
    Color(0xFF5B8DEF), Color(0xFFB45BDE), Color(0xFF4AC6B7), Color(0xFF8B93A7),
  ];

  @override
  Widget build(BuildContext context) {
    if (cats.isEmpty) return const SizedBox(height: 8);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          SizedBox(
            height: 180,
            child: PieChart(PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 40,
              sections: [
                for (var i = 0; i < cats.length; i++)
                  PieChartSectionData(
                    value: cats.values.elementAt(i),
                    title: '${(cats.values.elementAt(i) / cats.values.fold(0.0, (a, b) => a + b) * 100).toStringAsFixed(0)}%',
                    titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                    color: palette[i % palette.length],
                    radius: 48,
                  ),
              ],
            )),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (var i = 0; i < cats.length; i++)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 10, height: 10,
                      decoration: BoxDecoration(color: palette[i % palette.length], shape: BoxShape.circle)),
                  const SizedBox(width: 4),
                  Text(cats.keys.elementAt(i),
                      style: const TextStyle(fontSize: 12, color: AppColors.subtext)),
                ]),
            ],
          ),
        ]),
      ),
    );
  }
}

class _ExpenseTile extends StatelessWidget {
  final Expense e;
  const _ExpenseTile(this.e);

  @override
  Widget build(BuildContext context) {
    final time = '${e.createdAt.day}/${e.createdAt.month}';
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
      leading: CircleAvatar(
        backgroundColor: AppColors.cardAlt,
        child: Text(e.category[0], style: const TextStyle(color: AppColors.primary)),
      ),
      title: Text(e.category, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text('$time${e.isNeed ? ' · need' : ''}${e.note.isEmpty ? '' : ' · ${e.note}'}',
          style: const TextStyle(color: AppColors.subtext, fontSize: 12)),
      trailing: Text(rm(e.amount),
          style: TextStyle(
              color: e.isNeed ? AppColors.subtext : AppColors.danger,
              fontWeight: FontWeight.bold)),
      onTap: e.receiptPath == null ? null : () {
        showDialog(
          context: context,
          builder: (ctx) => Dialog(
            backgroundColor: Colors.transparent,
            child: GestureDetector(
              onTap: () => Navigator.pop(ctx),
              child: InteractiveViewer(
                child: Image.file(File(e.receiptPath!),
                    errorBuilder: (_, __, ___) => const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Receipt file missing',
                          style: TextStyle(color: Colors.white)),
                    )),
              ),
            ),
          ),
        );
      },
    );
  }
}

class AddExpenseSheet extends StatefulWidget {
  const AddExpenseSheet({super.key});

  @override
  State<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<AddExpenseSheet> {
  final amountCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  String category = 'Food';
  bool isNeed = false;
  String? receiptPath;
  final picker = ImagePicker();

  Future<void> _pickReceipt(ImageSource source) async {
    final x = await picker.pickImage(source: source, imageQuality: 70, maxWidth: 1600);
    if (x == null) return;
    // Copy into the app's own storage so the receipt stays even if the
    // original gallery file is deleted.
    final dir = await getApplicationDocumentsDirectory();
    final name = 'receipt_${DateTime.now().millisecondsSinceEpoch}${p.extension(x.path)}';
    final saved = await File(x.path).copy(p.join(dir.path, name));
    setState(() => receiptPath = saved.path);
  }

  void _chooseReceiptSource() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bg,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_library, color: AppColors.primary),
            title: const Text('Choose from gallery'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera, color: AppColors.primary),
            title: const Text('Take a photo'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
        ]),
      ),
    ).then((src) {
      if (src != null) _pickReceipt(src);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          left: 16, right: 16, top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Log expense', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        TextField(
          controller: amountCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Amount (RM)', prefixText: 'RM '),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in _ExpensesScreenState.categories)
              ChoiceChip(
                label: Text(c),
                selected: category == c,
                selectedColor: AppColors.primary,
                labelStyle: TextStyle(
                    color: category == c ? Colors.black : AppColors.subtext),
                onSelected: (_) => setState(() => category = c),
              ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: noteCtrl,
          decoration: const InputDecoration(labelText: 'Note (optional)'),
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('This is a need (essential)'),
          subtitle: const Text('Needs bypass the impulse brake',
              style: TextStyle(fontSize: 12, color: AppColors.subtext)),
          value: isNeed,
          activeColor: AppColors.primary,
          onChanged: (v) => setState(() => isNeed = v),
        ),
        const SizedBox(height: 8),
        // Receipt attachment
        if (receiptPath != null)
          Stack(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(File(receiptPath!),
                  height: 120, width: double.infinity, fit: BoxFit.cover),
            ),
            Positioned(
              right: 6, top: 6,
              child: GestureDetector(
                onTap: () => setState(() => receiptPath = null),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                      color: Colors.black54, shape: BoxShape.circle),
                  child: const Icon(Icons.close, size: 18, color: Colors.white),
                ),
              ),
            ),
          ])
        else
          OutlinedButton.icon(
            onPressed: _chooseReceiptSource,
            icon: const Icon(Icons.receipt_long, size: 18),
            label: const Text('Attach receipt (gallery or camera)'),
          ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: () {
            final amount = double.tryParse(amountCtrl.text.replaceAll(',', ''));
            if (amount == null || amount <= 0) return;
            Navigator.pop(context, Expense(
              amount: amount,
              category: category,
              note: noteCtrl.text.trim(),
              isNeed: isNeed,
              receiptPath: receiptPath,
              createdAt: DateTime.now(),
            ));
          },
          child: const Text('Save'),
        ),
      ]),
    );
  }
}
