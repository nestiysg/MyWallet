// Quick labels above a transaction's info: add your own, remove, saved
// with the account (finance.php labels / labels_save, website v94).

import 'dart:async';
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
import 'package:my_wallet/modules/finance/models/finance_group_model.dart';
import 'package:my_wallet/modules/finance_items/controllers/add_finance_item_controller.dart';
import 'package:my_wallet/modules/finance_items/services/quick_labels_service.dart';
import 'package:my_wallet/routes/app_pages.dart';
import 'package:my_wallet/routes/app_routes.dart';
import 'package:my_wallet/shared/services/budget_alert_service.dart';
import 'package:my_wallet/shared/services/data_change_service.dart';
import 'package:my_wallet/shared/services/status_service.dart';
import 'package:my_wallet/shared/services/storage_service.dart';
import 'package:my_wallet/shared/services/theme_service.dart';
import 'package:my_wallet/shared/services/tips_service.dart';
import 'package:my_wallet/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _now = DateTime.now();
final _user = {'id': 1, 'email': 'ann@example.com', 'name': 'Ann', 'role': 'user', 'country': 'SG'};
final _group = {
  'id': 'g1', 'name': 'Food', 'type': 'expenses', 'currency': 'SGD', 'limitAmount': 500, 'resetFrequency': 'monthly',
  'iconId': 'shopping', 'createdAt': _now.millisecondsSinceEpoch, 'updatedAt': _now.millisecondsSinceEpoch,
};

/// What nestiy.com holds; null = never changed. [_oldSite] answers like a website before v94.
Map<String, dynamic> _server = {'expenses': null, 'income': null};
var _oldSite = false;
var _saves = 0;

Future<http.Response> _handler(http.Request req) async {
  final q = req.url.queryParameters;
  http.Response json(Map<String, dynamic> b, [int status = 200]) =>
      http.Response(jsonEncode(b), status, headers: {'content-type': 'application/json'});
  if (req.url.path.endsWith('auth.php')) return json({'ok': true, 'user': _user});
  switch (q['action']) {
    case 'labels':
      if (_oldSite) return json({'ok': false, 'error': 'Unknown action.'}, 404);
      return json({'ok': true, 'labels': _server});
    case 'labels_save':
      if (_oldSite) return json({'ok': false, 'error': 'Unknown action.'}, 404);
      _saves++;
      final b = (jsonDecode(req.body) as Map).cast<String, dynamic>();
      _server = {..._server, b['type'] as String: b['labels']};
      return json({'ok': true, 'labels': b['labels']});
    case 'groups':
      return json({'ok': true, 'groups': [_group]});
    case 'group':
      return json({'ok': true, 'group': _group});
    default:
      return json({'ok': true, 'items': [], 'total': 0, 'count': 0, 'rules': [], 'spent': {}, 'upcoming': {}});
  }
}

Future<AddFinanceItemController> _start(WidgetTester tester) async {
  Get.reset();
  _saves = 0;
  SharedPreferences.setMockInitialValues({'nestiy_tour_seen': true});
  tester.view.physicalSize = const Size(1206, 2622);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await Get.putAsync(() => StorageService().init(), permanent: true);
  Get.put(ThemeService().init(), permanent: true);
  Get.put(TipsService().init(), permanent: true);
  Get.put(StatusService(), permanent: true);
  final api = Get.put(ApiClient(httpClient: MockClient(_handler)), permanent: true)..token = 't';
  Get.put(AuthService(api), permanent: true).user.value = AppUser.fromJson(_user);
  Get.put(DataChangeService(), permanent: true);
  Get.put(BudgetAlertService(), permanent: true);
  Get.put(BankMailService(), permanent: true);
  Get.put(QuickLabelsService().init(), permanent: true);
  await tester.pumpWidget(
    GetMaterialApp(
      theme: AppTheme.lightTheme,
      getPages: AppPages.routes,
      initialRoute: Routes.SETTINGS,
      builder: (context, child) => ColoredBox(color: AppTheme.backgroundColor, child: child),
    ),
  );
  await settle(tester);
  Get.toNamed(Routes.ADD_FINANCE_ITEM, arguments: {'groupId': 'g1', 'type': 'expenses'});
  await settle(tester);
  return Get.find<AddFinanceItemController>();
}

Future<void> _tap(WidgetTester tester, String key) async {
  final f = find.byKey(ValueKey(key));
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await settle(tester);
}

List<String> _names(Object? list) => [for (final l in (list as List)) (l as Map)['label'] as String];

void main() {
  setUp(() {
    _server = {'expenses': null, 'income': null};
    _oldSite = false;
  });

  testWidgets('add your own label: it shows, fills the info and is saved with the account', (tester) async {
    final c = await _start(tester);
    expect(find.text('Dining'), findsOneWidget);
    await _tap(tester, 'add-label');
    await tester.enterText(find.byKey(const ValueKey('label-name')), 'Kopi');
    await _tap(tester, 'icon-coffee');
    await _tap(tester, 'label-save');
    expect(find.text('Kopi'), findsNWidgets(2)); // the new chip, and the info it filled in
    expect(c.noteController.text, 'Kopi');
    expect(_names(_server['expenses']).last, 'Kopi');
    expect((_server['expenses'] as List).last, {'label': 'Kopi', 'icon': 'coffee'});

    // The same name again is refused.
    await _tap(tester, 'add-label');
    await tester.enterText(find.byKey(const ValueKey('label-name')), 'kopi');
    await _tap(tester, 'label-save');
    expect(find.textContaining('already have'), findsOneWidget);
    await done(tester);
  });

  testWidgets('remove labels and reset them', (tester) async {
    await _start(tester);
    await _tap(tester, 'edit-labels');
    await _tap(tester, 'remove-label-Baby');
    await _tap(tester, 'remove-label-Fuel');
    expect(_names(_server['expenses']), isNot(contains('Baby')));
    expect(_names(_server['expenses']).length, QuickLabelsService.defaultExpenses.length - 2);
    Get.back();
    await settle(tester);
    expect(find.text('Baby'), findsNothing);
    expect(find.text('Dining'), findsOneWidget);

    await _tap(tester, 'edit-labels');
    await _tap(tester, 'reset-labels');
    await _tap(tester, 'reset-confirm');
    expect(_names(_server['expenses']), contains('Baby'));
    Get.back();
    await settle(tester);
    expect(find.text('Baby'), findsOneWidget);
    await done(tester);
  });

  testWidgets("the account's labels come from nestiy.com", (tester) async {
    _server = {
      'expenses': [
        {'label': 'Pet food', 'icon': 'meat'},
        {'label': 'Groceries', 'icon': 'groceries'},
      ],
      'income': null,
    };
    await _start(tester);
    expect(find.text('Pet food'), findsOneWidget);
    expect(find.text('Dining'), findsNothing);
    expect(Get.find<QuickLabelsService>().income.length, QuickLabelsService.defaultIncome.length);
    await done(tester);
  });

  testWidgets('with an older website the labels stay on the phone and are sent later', (tester) async {
    _oldSite = true;
    await _start(tester);
    await _tap(tester, 'edit-labels');
    await _tap(tester, 'remove-label-Drinks');
    Get.back();
    await settle(tester);
    expect(find.text('Drinks'), findsNothing);
    expect(_server['expenses'], isNull);

    // The website gets v94: the next refresh sends the phone's labels.
    _oldSite = false;
    await tester.runAsync(() => Get.find<QuickLabelsService>().refreshFromServer());
    await settle(tester);
    expect(_names(_server['expenses']), isNot(contains('Drinks')));
    expect(_saves, 1);
    expect(Get.find<QuickLabelsService>().of(FinanceGroupType.expenses).any((l) => l.label == 'Drinks'), isFalse);
    await done(tester);
  });
}

Future<void> done(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}
