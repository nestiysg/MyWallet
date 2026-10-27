// The home graph follows the period: switching to All draws all the data,
// asking nestiy.com only for the days it allows (at most 40 years).

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_wallet/api/api_client.dart';
import 'package:my_wallet/models/app_user.dart';
import 'package:my_wallet/modules/auth/services/auth_service.dart';
import 'package:my_wallet/modules/bank_mail/services/bank_mail_service.dart';
import 'package:my_wallet/modules/dashboard/controllers/cashflow_chart_controller.dart';
import 'package:my_wallet/modules/finance/controllers/finance_controller.dart';
import 'package:my_wallet/modules/pro/services/pro_service.dart';
import 'package:my_wallet/routes/app_pages.dart';
import 'package:my_wallet/routes/app_routes.dart';
import 'package:my_wallet/shared/services/budget_alert_service.dart';
import 'package:my_wallet/shared/services/data_change_service.dart';
import 'package:my_wallet/shared/services/storage_service.dart';
import 'package:my_wallet/shared/services/theme_service.dart';
import 'package:my_wallet/shared/services/tips_service.dart';
import 'package:my_wallet/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _now = DateTime.now();
final _first = DateTime(_now.year - 1, 2, 3, 12);
int _ms(DateTime d) => d.millisecondsSinceEpoch;

final _items = [
  (_first, 'g1', 120.0),
  (DateTime(_now.year, _now.month, 1, 12), 'g1', 40.0),
  (DateTime(_now.year, _now.month, 1, 9), 'g2', 3000.0),
];

/// How many "daily" requests to turn away first (as a busy server does).
var _refuseDaily = 0;

Future<http.Response> _server(http.Request req) async {
  final q = req.url.queryParameters;
  http.Response json(Map<String, dynamic> b, [int status = 200]) =>
      http.Response(jsonEncode(b), status, headers: {'content-type': 'application/json'});
  if (req.url.path.endsWith('auth.php')) return json({'ok': true, 'user': _user});
  int? ms(String k) => q[k] == null ? null : int.parse(q[k]!);
  bool inRange(DateTime d) =>
      (ms('start') == null || _ms(d) >= ms('start')!) && (ms('end') == null || _ms(d) <= ms('end')!);
  switch (q['action']) {
    case 'groups':
      Map<String, dynamic> g(String id, String type) => {
        'id': id,
        'name': id,
        'type': type,
        'currency': 'SGD',
        'limitAmount': 500,
        'resetFrequency': 'monthly',
        'iconId': 'wallet',
        'createdAt': _ms(_first),
        'updatedAt': _ms(_first),
      };
      return json({
        'ok': true,
        'groups': [g('g1', 'expenses'), g('g2', 'income')],
      });
    case 'daily':
      if (_refuseDaily > 0) {
        _refuseDaily--;
        return http.Response('<html>503 Service Unavailable</html>', 503);
      }
      // as api/finance.php: longer ranges are refused
      if (ms('end')! - ms('start')! > 40 * 366 * 86400000) return json({'ok': false, 'error': 'Range too long.'}, 400);
      final days = <String, List<double>>{};
      for (final (d, g, a) in _items.where((i) => inRange(i.$1))) {
        final k = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
        days.putIfAbsent(k, () => [0, 0])[g == 'g2' ? 0 : 1] += a;
      }
      return json({'ok': true, 'days': days});
    case 'summary':
      final spent = <String, double>{};
      for (final (_, g, a) in _items.where((i) => inRange(i.$1))) {
        spent[g] = (spent[g] ?? 0) + a;
      }
      return json({'ok': true, 'spent': spent, 'upcoming': {}, 'rules': []});
    case 'items':
      final list = [
        for (final (d, g, a) in _items.where((i) => i.$2 == q['groupId'] && inRange(i.$1)))
          {
            'id': 'i${_ms(d)}',
            'itemCode': 'x',
            'type': g == 'g2' ? 'income' : 'expenses',
            'groupId': g,
            'amount': a,
            'date': _ms(d),
            'isRecurring': false,
          },
      ]..sort((a, b) => (a['date'] as int).compareTo(b['date'] as int));
      return json({'ok': true, 'items': list, 'total': 0, 'count': list.length});
    default:
      return json({'ok': true, 'items': [], 'rules': [], 'spent': {}, 'upcoming': {}});
  }
}

final _user = {'id': 1, 'email': 'ann@example.com', 'name': 'Ann', 'role': 'user', 'country': 'SG'};

Future<void> _start(WidgetTester tester) async {
  Get.reset();
  SharedPreferences.setMockInitialValues({'nestiy_tour_seen': true});
  tester.view.physicalSize = const Size(2400, 6000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await Get.putAsync(() => StorageService().init(), permanent: true);
  Get.put(ThemeService().init(), permanent: true);
  Get.put(TipsService().init(), permanent: true);
  final api = Get.put(ApiClient(httpClient: MockClient(_server)), permanent: true)..token = 't';
  Get.put(AuthService(api), permanent: true).user.value = AppUser.fromJson(_user);
  Get.put(ProService(store: null).init(), permanent: true);
  Get.put(DataChangeService(), permanent: true);
  Get.put(BudgetAlertService(), permanent: true);
  Get.put(BankMailService(), permanent: true);
  await tester.pumpWidget(
    GetMaterialApp(theme: AppTheme.lightTheme, getPages: AppPages.routes, initialRoute: Routes.HOME),
  );
  await settle(tester);
}

void main() {
  testWidgets('switching from Weekly to All redraws the graph with all the data', (tester) async {
    await _start(tester);
    final finance = Get.find<FinanceController>();
    final chart = Get.find<CashflowChartController>();
    await finance.selectPeriod(FinancePeriod.weekly);
    await settle(tester);
    expect(chart.buckets.length, 7);

    await finance.selectPeriod(FinancePeriod.all);
    await settle(tester);
    expect(chart.unit.value, CashflowUnit.month);
    expect(chart.buckets.first.start, DateTime(_first.year, _first.month));
    double sum(double Function(CashflowBucket) f) => chart.buckets.fold(0, (t, b) => t + f(b));
    expect(sum((b) => b.expenses), 160);
    expect(sum((b) => b.income), 3000);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('the graph draws on first open even if the website turns the first request away', (tester) async {
    _refuseDaily = 1;
    await _start(tester);
    await settle(tester);
    final chart = Get.find<CashflowChartController>();
    expect(_refuseDaily, 0);
    expect(chart.buckets.fold<double>(0, (t, b) => t + b.income), 3000);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}
