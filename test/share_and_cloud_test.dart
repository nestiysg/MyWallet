// Sharing one transaction by link (its own split, receipt attached), and
// the app's settings kept with the account (website v99).

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_wallet/api/api_client.dart';
import 'package:my_wallet/models/app_user.dart';
import 'package:my_wallet/modules/auth/services/auth_service.dart';
import 'package:my_wallet/modules/bank_mail/services/bank_mail_service.dart';
import 'package:my_wallet/modules/finance_items/controllers/add_finance_item_controller.dart';
import 'package:my_wallet/modules/finance_items/models/finance_item_model.dart';
import 'package:my_wallet/modules/finance_items/services/quick_labels_service.dart';
import 'package:my_wallet/modules/owed/owed_sheet.dart';
import 'package:my_wallet/modules/shared_groups/models/shared_models.dart';
import 'package:my_wallet/routes/app_pages.dart';
import 'package:my_wallet/routes/app_routes.dart';
import 'package:my_wallet/shared/services/budget_alert_service.dart';
import 'package:my_wallet/shared/services/cloud_settings_service.dart';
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

final _posts = <String, List<Map<String, dynamic>>>{};
Map<String, dynamic> _settings = {};
Map<String, dynamic>? _existingShare;

Future<http.Response> _handler(http.Request req) async {
  final q = req.url.queryParameters;
  http.Response json(Map<String, dynamic> b, [int status = 200]) =>
      http.Response(jsonEncode(b), status, headers: {'content-type': 'application/json'});
  if (req.url.path.endsWith('auth.php')) return json({'ok': true, 'user': _user});
  final action = q['action'] ?? '';
  Map<String, dynamic> b = {};
  if (req.method == 'POST') {
    b = (jsonDecode(req.body) as Map).cast<String, dynamic>();
    _posts.putIfAbsent(action, () => []).add(b);
  }
  switch (action) {
    case 'groups':
      return json({'ok': true, 'groups': [_group]});
    case 'group':
      return json({'ok': true, 'group': _group});
    case 'item_save':
      return json({
        'ok': true,
        'item': {
          'id': 'i9', 'itemCode': b['itemCode'], 'type': 'expenses', 'groupId': 'g1', 'groupName': 'Food',
          'currency': 'SGD', 'amount': b['amount'], 'note': b['note'], 'date': b['date'], 'isRecurring': false,
        },
      });
    case 'item_share':
      return json({
        'ok': true,
        'share': {
          'code': 'AbCdEfGh23', 'url': 'https://www.nestiy.com/wallet-share.html?code=AbCdEfGh23', 'mode': b['mode'],
          'people': b['people'], 'hasReceipt': false,
        },
        'message': 'Ann shared "Dinner" (SGD 90.00) with you: https://www.nestiy.com/wallet-share.html?code=AbCdEfGh23',
      });
    case 'item_share_get':
      return json({'ok': true, 'share': _existingShare, 'message': 'm'});
    case 'item_share_delete':
    case 'item_share_paid':
      return json({'ok': true});
    case 'owed':
      return json({
        'ok': true,
        'owe': [
          {'name': 'Ben', 'amount': 25, 'currency': 'SGD', 'source': 'group', 'groupId': 'g2', 'groupName': 'Trip'},
        ],
        'owed': [
          {'name': 'Cat', 'amount': 40, 'currency': 'SGD', 'source': 'link', 'itemId': 'i9', 'note': 'Dinner', 'date': _now.millisecondsSinceEpoch, 'groupId': 'g1', 'groupName': 'Food'},
          {'name': 'Dan', 'amount': 10.5, 'currency': 'SGD', 'source': 'group', 'groupId': 'g2', 'groupName': 'Trip'},
        ],
      });
    case 'settings':
      return json({'ok': true, 'settings': _settings, 'now': _now.millisecondsSinceEpoch});
    case 'settings_save':
      final incoming = (b['settings'] as Map).cast<String, dynamic>();
      _settings = {..._settings, ...incoming};
      return json({'ok': true, 'settings': _settings, 'now': _now.millisecondsSinceEpoch});
    default:
      return json({'ok': true, 'items': [], 'total': 0, 'count': 0, 'rules': [], 'spent': {}, 'upcoming': {}, 'labels': {}});
  }
}

String? _clipboard;

Future<void> _boot(WidgetTester tester, {Map<String, Object> prefs = const {}}) async {
  Get.reset();
  _posts.clear();
  SharedPreferences.setMockInitialValues({'nestiy_tour_seen': true, ...prefs});
  tester.view.physicalSize = const Size(1206, 2622);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') _clipboard = (call.arguments as Map)['text'] as String?;
    return null;
  });
  await Get.putAsync(() => StorageService().init(), permanent: true);
  Get.put(ThemeService().init(), permanent: true);
  Get.put(TipsService().init(), permanent: true);
  Get.put(StatusService(), permanent: true);
  final api = Get.put(ApiClient(httpClient: MockClient(_handler)), permanent: true)..token = 't';
  Get.put(AuthService(api), permanent: true).user.value = AppUser.fromJson(_user);
  Get.put(DataChangeService(), permanent: true);
  Get.put(CloudSettingsService().init(listen: false), permanent: true);
  Get.put(BudgetAlertService(), permanent: true);
  Get.put(BankMailService(), permanent: true);
  Get.put(QuickLabelsService().init(sync: false), permanent: true);
  await tester.pumpWidget(
    GetMaterialApp(
      theme: AppTheme.lightTheme,
      getPages: AppPages.routes,
      initialRoute: Routes.SETTINGS,
      builder: (context, child) => ColoredBox(color: AppTheme.backgroundColor, child: child),
    ),
  );
  await settle(tester);
}

Future<void> _tap(WidgetTester tester, String key) async {
  final f = find.byKey(ValueKey(key));
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await settle(tester);
}

void main() {
  test("a transaction shared by link counts only this user's share", () {
    FinanceItemModel item(Object? share, double amount) => FinanceItemModel.fromJson({
      'id': 'i', 'type': 'expenses', 'amount': amount, 'date': 0, 'isRecurring': false, 'linkShare': share,
    });
    expect(item(null, 90).myAmount, 90);
    expect(item({'mode': 'equal', 'myAmount': 30, 'people': 3, 'othersOwe': 60}, 90).myAmount, 30);
    expect(item({'mode': 'equal', 'myAmount': 30, 'people': 3, 'othersOwe': 60}, -90).myAmount, -30);
  });

  testWidgets('Owe and Owed: each person, the amount and the total', (tester) async {
    await _boot(tester);
    OwedSheet.show(owe: false);
    await settle(tester);
    expect(find.text('Owed to you'), findsOneWidget);
    expect(find.text('Cat'), findsOneWidget);
    expect(find.text('Dan'), findsOneWidget);
    expect(find.text('SGD 50.50'), findsOneWidget); // the total
    await _tap(tester, 'owed-paid-0'); // Cat paid (shared by link)
    expect(_posts['item_share_paid']!.single, {'itemId': 'i9', 'name': 'Cat', 'paid': true});
    expect(find.byKey(const ValueKey('owed-paid-1')), findsNothing); // a group's balance is settled in the group
    Get.back();
    await settle(tester);

    OwedSheet.show(owe: true);
    await settle(tester);
    expect(find.text('You owe'), findsOneWidget);
    expect(find.text('Ben'), findsOneWidget);
    expect(find.text('SGD 25.00'), findsNWidgets(2)); // the line and the total
    await done(tester);
  });

  setUp(() {
    _settings = {};
    _existingShare = null;
    _clipboard = null;
  });

  testWidgets('share a new expense: its own split, then a link to send', (tester) async {
    await _boot(tester);
    Get.toNamed(Routes.ADD_FINANCE_ITEM, arguments: {'groupId': 'g1', 'type': 'expenses'});
    await settle(tester);
    final c = Get.find<AddFinanceItemController>();
    c.amountController.text = '90';
    c.noteController.text = 'Dinner';
    c.onGroupChanged(c.groups.first);
    await settle(tester);

    await _tap(tester, 'share-switch');
    expect(c.share.on.value, isTrue);
    expect(find.text('Save & share'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('share-name-0')), 'Ben');
    await _tap(tester, 'share-add');
    await tester.enterText(find.byKey(const ValueKey('share-name-1')), 'Cat');
    await settle(tester);
    expect(find.text('SGD 30.00'), findsNWidgets(3)); // equally: 90 / 3
    // Your own share, under the amount: what counts in your expenses.
    expect(find.text('Your share  SGD 30.00'), findsOneWidget);
    expect(find.textContaining('Others owe you SGD 60.00'), findsOneWidget);

    // Exact amounts that don't add up are refused before anything is saved.
    await _tap(tester, 'share-exact');
    await tester.enterText(find.byKey(const ValueKey('share-value-me')), '40');
    await tester.enterText(find.byKey(const ValueKey('share-value-0')), '30');
    await tester.enterText(find.byKey(const ValueKey('share-value-1')), '10');
    await settle(tester);
    expect(find.textContaining('Left to split'), findsOneWidget);
    unawaited(c.saveItem());
    await settle(tester);
    expect(_posts['item_save'], isNull);

    await tester.enterText(find.byKey(const ValueKey('share-value-1')), '20');
    await settle(tester);
    expect(find.text('Adds up ✓'), findsOneWidget);
    unawaited(c.saveItem());
    await settle(tester);
    expect(_posts['item_save'], hasLength(1));
    final share = _posts['item_share']!.single;
    expect(share['itemId'], 'i9');
    expect(share['mode'], 'exact');
    expect(share['people'], [
      {'isMe': true, 'value': 40.0},
      {'name': 'Ben', 'value': 30.0},
      {'name': 'Cat', 'value': 20.0},
    ]);
    // No share sheet in tests: the message with its link is copied instead.
    expect(_clipboard, contains('wallet-share.html?code=AbCdEfGh23'));
    // The names are offered next time (kept with the account).
    expect(Get.find<StorageService>().getStringList('share_recent_people'), ['Ben', 'Cat']);
    await done(tester);
  });

  testWidgets("an existing transaction's link: shown, and turned off", (tester) async {
    _existingShare = {
      'code': 'AbCdEfGh23', 'url': 'u', 'mode': 'percent', 'hasReceipt': true,
      'people': [
        {'name': 'Ann', 'isMe': true, 'value': 60, 'amount': 30},
        {'name': 'Ben', 'isMe': false, 'value': 40, 'amount': 20},
      ],
    };
    await _boot(tester);
    final item = FinanceItemModel.fromJson({
      'id': 'i9', 'itemCode': 'FTX-AB-12', 'type': 'expenses', 'groupId': 'g1', 'groupName': 'Food',
      'currency': 'SGD', 'amount': 50, 'note': 'Lunch', 'date': _now.millisecondsSinceEpoch, 'isRecurring': false,
    });
    Get.toNamed(Routes.ADD_FINANCE_ITEM, arguments: item);
    await settle(tester);
    final c = Get.find<AddFinanceItemController>();
    expect(c.share.on.value, isTrue);
    expect(c.share.mode.value, SplitMode.percent);
    expect(c.share.people.single.name.text, 'Ben');
    expect(c.share.myValue.text, '60');
    await _tap(tester, 'share-switch');
    unawaited(c.saveItem());
    await settle(tester);
    expect(_posts['item_share_delete']!.single['itemId'], 'i9');
    await done(tester);
  });

  testWidgets('settings: newer ones from the account apply here, changes here are sent', (tester) async {
    _settings = {
      'theme_mode': {'value': 'dark', 'at': _now.millisecondsSinceEpoch},
      'bank_mail_email': {'value': 'ann@gmail.com', 'at': _now.millisecondsSinceEpoch},
      'bank_mail_senders': {'value': ['alerts@dbs.com'], 'at': _now.millisecondsSinceEpoch},
      'secret_thing': {'value': 'pw', 'at': _now.millisecondsSinceEpoch, 'secret': true},
    };
    await _boot(tester, prefs: {'finance_amounts_hidden': true});
    final cloud = Get.find<CloudSettingsService>();
    String? secret;
    cloud.register('secret_thing', CloudAdapter(secret: true, read: () async => secret, write: (v) async => secret = v as String?));
    await tester.runAsync(cloud.sync);
    await settle(tester);
    final storage = Get.find<StorageService>();
    expect(storage.getString('theme_mode'), 'dark');
    expect(Get.find<ThemeService>().mode.value, ThemeMode.dark);
    expect(Get.find<BankMailService>().email.value, 'ann@gmail.com');
    expect(Get.find<BankMailService>().senders, ['alerts@dbs.com']);
    expect(secret, 'pw');
    // Set on this phone before: sent to the account.
    expect(_posts['settings_save']!.last['settings'], contains('finance_amounts_hidden'));

    // A change here is sent (after a moment), the secret one marked secret.
    await Get.find<TipsService>().dismiss('finance_groups');
    secret = 'new';
    cloud.changed('secret_thing');
    await tester.pump(const Duration(seconds: 3)); // the short wait before sending
    await settle(tester);
    final sent = _posts['settings_save']!.last['settings'] as Map;
    expect(sent['nestiy_tips_dismissed']['value'], ['finance_groups']);
    expect(sent['secret_thing'], {'value': 'new', 'at': isA<int>(), 'secret': true});

    // An older value from the account doesn't undo a newer change here.
    _settings['nestiy_tips_dismissed'] = {'value': <String>[], 'at': 1};
    await tester.runAsync(cloud.sync);
    expect(storage.getStringList('nestiy_tips_dismissed'), ['finance_groups']);

    // Signing out clears this phone, never the account.
    final before = _posts['settings_save']!.length;
    await tester.runAsync(() => Get.find<AuthService>().logout());
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);
    expect(_posts['settings_save']!.length, before);
    expect(_settings['bank_mail_email']['value'], 'ann@gmail.com');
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
