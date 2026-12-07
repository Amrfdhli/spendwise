import 'package:flutter/material.dart';

import 'db/holder.dart';
import 'logic/notifier.dart';
import 'screens/brake_screen.dart';
import 'screens/coach_screen.dart';
import 'screens/expenses_screen.dart';
import 'screens/feedback_screen.dart';
import 'screens/goals_screen.dart';
import 'screens/home_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Notifier.instance.init();
  await AppDbHolder.db; // open DB early (creates default Emergency Fund goal)
  runApp(const SpendWiseApp());
}

class SpendWiseApp extends StatelessWidget {
  const SpendWiseApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'SpendWise',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const RootShell(),
      );
}

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(onNavigate: _goTo),
      ExpensesScreen(),
      BrakeScreen(),
      GoalsScreen(),
      CoachScreen(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(['Home', 'Expenses', 'Impulse brake', 'Goals', 'Coach'][_tab],
            style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline),
            tooltip: 'Send feedback (no sign-in)',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const FeedbackScreen())),
          ),
        ],
      ),
      body: screens[_tab],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.subtext,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: 'Expenses'),
          BottomNavigationBarItem(icon: Icon(Icons.pause_circle), label: 'Brake'),
          BottomNavigationBarItem(icon: Icon(Icons.savings), label: 'Goals'),
          BottomNavigationBarItem(icon: Icon(Icons.psychology), label: 'Coach'),
        ],
      ),
    );
  }

  void _goTo(int index) => setState(() => _tab = index);
}
