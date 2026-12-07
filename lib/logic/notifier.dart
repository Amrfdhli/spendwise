import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class Notifier {
  static final Notifier instance = Notifier._();
  Notifier._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(const InitializationSettings(android: android));
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    _ready = true;
  }

  Future<void> holdExpired(String item, double amount) async {
    await init();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'holds',
        'Purchase holds',
        channelDescription: 'Cooldown timers for impulse purchases',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    await _plugin.show(
      item.hashCode,
      '24h passed — do you still want it?',
      'You held "$item" (RM${amount.toStringAsFixed(0)}). Open SpendWise to decide.',
      details,
    );
  }

  /// Popup alert when daily spending nears or exceeds the budget.
  Future<void> budgetAlert({
    required double spentToday,
    required double budget,
  }) async {
    await init();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'budget',
        'Budget alerts',
        channelDescription: 'Warnings when daily spending nears or exceeds your budget',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    final pct = (spentToday / budget * 100).round();
    String title;
    String body;
    if (spentToday >= budget) {
      title = '⚠️ Daily budget exceeded!';
      body = 'You have spent RM${spentToday.toStringAsFixed(0)} today — '
          '$pct% of your RM${budget.toStringAsFixed(0)} budget. '
          'Put the next want on a 24h hold instead.';
    } else if (spentToday >= budget * 0.8) {
      title = 'Getting close to your daily limit';
      body = 'RM${spentToday.toStringAsFixed(0)} of RM${budget.toStringAsFixed(0)} spent ($pct%). '
          'Only RM${(budget - spentToday).toStringAsFixed(0)} left today — think twice before buying.';
    } else {
      return; // under 80%: no alert
    }
    await _plugin.show(1001, title, body, details);
  }
}
