import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../api/finance_api.dart';
import '../../modules/auth/services/auth_service.dart';
import '../../modules/finance/models/finance_group_model.dart';
import '../../modules/finance_items/services/carry_forward_service.dart';
import 'storage_service.dart';

/// Sends a phone notification when an expense group goes over its budget.
///
/// Each group is checked against its own real budget cycle (a weekly
/// budget against this week, a yearly one against this year, a budget
/// that never resets against all its spending), whatever period the
/// Expenses tab is showing: a yearly budget's monthly share running out
/// is not an alarm. A group alerts once per cycle; the next cycle can
/// alert again.
///
/// The check runs when the app opens or comes back to the front, and
/// whenever the budgets reload (e.g. after adding a transaction). There is
/// no server push, so spending added elsewhere (the website, My Grocery)
/// shows up the next time the app is opened.
class BudgetAlertService extends GetxService with WidgetsBindingObserver {
  static const _enabledKey = 'budget_alerts_enabled';
  static const _sentKey = 'budget_alerts_sent';

  final _api = FinanceApi();
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool _checking = false;

  final enabled = true.obs;

  StorageService get _storage => Get.find<StorageService>();

  /// Settings from another phone arrived (CloudSettingsService).
  void reload() => enabled.value = _storage.getBool(_enabledKey) ?? true;

  Future<BudgetAlertService> init() async {
    enabled.value = _storage.getBool(_enabledKey) ?? true;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          // Ask for permission only when there is something to alert about.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (_) {
      // No notifications on this platform; the app works without them.
    }
    WidgetsBinding.instance.addObserver(this);
    return this;
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) check();
  }

  /// Settings switch. Turning alerts on asks for permission straight away.
  Future<void> setEnabled(bool value) async {
    enabled.value = value;
    await _storage.setBool(_enabledKey, value);
    if (value) {
      await _requestPermission();
      await check();
    }
  }

  Future<bool> _requestPermission() async {
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return await ios.requestPermissions(alert: true, badge: true, sound: true) ?? false;
    }
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    return false;
  }

  /// Looks for expense groups over budget in their current cycle and
  /// notifies the new ones. Safe to call often.
  Future<void> check() async {
    if (!_ready || !enabled.value || _checking) return;
    if (Get.find<AuthService>().user.value == null) return;
    _checking = true;
    try {
      final groups = (await _api.groups())
          .where((g) =>
              g.type == FinanceGroupType.expenses && g.isActive && !g.closed && g.limitAmount > 0)
          .toList();
      if (groups.isEmpty) return;

      // One summary request per budget cycle in use.
      final spentByCycle = <BudgetResetFrequency, Map<String, double>>{};
      for (final frequency in {for (final g in groups) g.resetFrequency}) {
        final (start, end) = _currentCycle(frequency);
        spentByCycle[frequency] = (await _api.summary(start: start, end: end)).spent;
      }

      final sent = (_storage.getStringList(_sentKey) ?? const <String>[]).toSet();
      final stillCurrent = <String>{};
      final toSend = <(FinanceGroupModel, double, double, String)>[];
      for (final g in groups) {
        final (start, _) = _currentCycle(g.resetFrequency);
        final key = '${g.id}|${DateFormat('yyyy-MM-dd').format(start)}';
        final spent = spentByCycle[g.resetFrequency]?[g.id] ?? 0;
        // This cycle's budget, with last cycle's balance if it was carried forward.
        final limit = g.limitAmount + (CarryForwardService.maybe?.extraFor(g, start) ?? 0);
        if (spent <= limit) continue;
        stillCurrent.add(key);
        if (!sent.contains(key)) toSend.add((g, spent, limit, key));
      }

      if (toSend.isNotEmpty && await _requestPermission()) {
        for (final (group, spent, limit, key) in toSend) {
          await _notify(group, spent, limit);
          stillCurrent.add(key);
        }
      } else {
        // Not allowed to notify: try again next time.
        stillCurrent.removeAll(toSend.map((t) => t.$4));
      }
      // Only this cycle's keys are kept, so the list stays small.
      await _storage.setStringList(_sentKey, stillCurrent.toList());
    } catch (_) {
      // Offline or signed out mid-check: the next check tries again.
    } finally {
      _checking = false;
    }
  }

  /// Shows a notification for another feature (e.g. new bank
  /// transactions to review). Asks for permission first if needed.
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
  }) async {
    if (!_ready || !await _requestPermission()) return;
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }

  Future<void> _notify(FinanceGroupModel group, double spent, double limit) async {
    final money = NumberFormat.simpleCurrency(name: group.currency);
    final cycle = switch (group.resetFrequency) {
      BudgetResetFrequency.daily => 'today',
      BudgetResetFrequency.weekly => 'this week',
      BudgetResetFrequency.monthly => 'this month',
      BudgetResetFrequency.yearly => 'this year',
      BudgetResetFrequency.none => 'in total',
    };
    await _plugin.show(
      id: group.id.hashCode & 0x7fffffff,
      title: 'Over budget: ${group.name}',
      body: 'You’ve spent ${money.format(spent)} of your ${money.format(limit)} budget $cycle.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'budget_alerts',
          'Over-budget alerts',
          channelDescription: 'When a budget group goes over its limit',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  // The current budget cycle up to today (all time for a budget that
  // never resets).
  (DateTime, DateTime) _currentCycle(BudgetResetFrequency frequency) {
    final now = DateTime.now();
    final (start, _) = frequency.cycleRange(now);
    return (start, DateTime(now.year, now.month, now.day, 23, 59, 59));
  }
}
