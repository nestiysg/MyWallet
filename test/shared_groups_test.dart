// Shared groups, +/− transactions and closed groups, against a fake
// nestiy.com (finance.php v92).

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
import 'package:my_wallet/modules/finance_items/controllers/add_finance_item_controller.dart';
import 'package:my_wallet/modules/shared_groups/models/shared_models.dart';
import 'package:my_wallet/modules/shared_groups/services/shared_groups_service.dart';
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

Map<String, dynamic> _groupJson({bool shared = true}) => {
  'id': 'g1', 'name': 'Trip', 'type': 'expenses', 'currency': 'SGD', 'limitAmount': 0, 'resetFrequency': 'never',
  'iconId': 'shopping', 'createdAt': _now.millisecondsSinceEpoch, 'updatedAt': _now.millisecondsSinceEpoch,
  'shared': shared, 'ownerId': 1, 'isOwner': true, 'emailNotify': true,
  'members': shared
      ? [
          {'id': 1, 'name': 'Ann', 'isOwner': true},
          {'id': 2, 'name': 'Ben', 'isOwner': false},
          {'id': 3, 'name': 'Cat', 'isOwner': false},
        ]
      : [],
};

var _shared = true;
final _posts = <String, Map<String, dynamic>>{};

Map<String, dynamic> _details() => {
  'ok': true,
  'group': _groupJson(),
  'people': [
    {'id': 1, 'name': 'Ann', 'isOwner': true, 'paid': 0, 'share': 20, 'net': -20},
    {'id': 2, 'name': 'Ben', 'paid': 60, 'share': 20, 'net': 40},
    {'id': 3, 'name': 'Cat', 'paid': 0, 'share': 20, 'net': -20},
  ],
  'settleUp': [
    {'from': 1, 'to': 2, 'amount': 20},
    {'from': 3, 'to': 2, 'amount': 20},
  ],
};

Future<http.Response> _server(http.Request req) async {
  final q = req.url.queryParameters;
  http.Response json(Map<String, dynamic> b) =>
      http.Response(jsonEncode(b), 200, headers: {'content-type': 'application/json'});
  if (req.url.path.endsWith('auth.php')) return json({'ok': true, 'user': _user});
  final action = q['action'];
  if (req.method == 'POST' && action != null) {
    _posts[action] = (jsonDecode(req.body) as Map).cast<String, dynamic>();
  }
  switch (action) {
    case 'groups':
      return json({'ok': true, 'groups': [_groupJson(shared: _shared)]});
    case 'group':
      return json({'ok': true, 'group': _groupJson(shared: _shared)});
    case 'shared_group':
    case 'shared_settle':
      return json(_details());
    case 'shared_invite':
      return json({
        'ok': true, 'code': 'ABCD2345', 'url': 'https://www.nestiy.com/wallet-join.html?code=ABCD2345',
        'message': 'Join my group', 'expiresAt': _now.add(const Duration(days: 7)).millisecondsSinceEpoch,
      });
    case 'item_save':
      final b = _posts['item_save']!;
      return json({
        'ok': true,
        'item': {
          'id': 'i1', 'itemCode': b['itemCode'], 'type': 'expenses', 'groupId': 'g1', 'groupName': 'Trip',
          'currency': 'SGD', 'amount': b['amount'], 'note': b['note'], 'date': b['date'], 'isRecurring': false,
        },
      });
    default:
      return json({'ok': true, 'items': [], 'total': 0, 'count': 0, 'rules': [], 'spent': {}, 'upcoming': {}});
  }
}

Future<void> _start(WidgetTester tester, {bool shared = true}) async {
  Get.reset();
  _shared = shared;
  _posts.clear();
  SharedPreferences.setMockInitialValues({'nestiy_tour_seen': true});
  tester.view.physicalSize = const Size(1206, 2622);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await Get.putAsync(() => StorageService().init(), permanent: true);
  Get.put(ThemeService().init(), permanent: true);
  Get.put(TipsService().init(), permanent: true);
  Get.put(StatusService(), permanent: true);
  final api = Get.put(ApiClient(httpClient: MockClient(_server)), permanent: true)..token = 't';
  Get.put(AuthService(api), permanent: true).user.value = AppUser.fromJson(_user);
  Get.put(DataChangeService(), permanent: true);
  Get.put(BudgetAlertService(), permanent: true);
  Get.put(BankMailService(), permanent: true);
  await tester.pumpWidget(
    GetMaterialApp(
      theme: AppTheme.lightTheme,
      getPages: AppPages.routes,
      initialRoute: Routes.SETTINGS,
      builder: (context, child) => ColoredBox(color: AppTheme.backgroundColor, child: child),
    ),
  );
  await settle(tester);
  Get.toNamed(Routes.financeItems('g1', 'Trip'));
  await settle(tester);
}

Future<AddFinanceItemController> _openAdd(WidgetTester tester) async {
  Get.toNamed(Routes.ADD_FINANCE_ITEM, arguments: {'groupId': 'g1', 'type': 'expenses'});
  await settle(tester);
  final c = Get.find<AddFinanceItemController>();
  c.amountController.text = '60';
  c.noteController.text = 'Dinner';
  c.onGroupChanged(c.groups.first);
  await settle(tester);
  return c;
}

void main() {
  test('invitation links give the code', () {
    expect(SharedGroupsService.inviteCode(Uri.parse('mywallet://shared/join?code=abcd2345')), 'ABCD2345');
    expect(SharedGroupsService.inviteCode(Uri.parse('https://www.nestiy.com/wallet-join.html?code=ABCD2345')), 'ABCD2345');
    expect(SharedGroupsService.inviteCode(Uri.parse('https://www.nestiy.com/')), isNull);
  });

  testWidgets('a personal transaction can be cash in (+)', (tester) async {
    await _start(tester, shared: false);
    final c = await _openAdd(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('direction-in')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('direction-in')));
    await settle(tester);
    expect(c.moneyIn, isTrue);
    unawaited(c.saveItem());
    await settle(tester);
    expect(_posts['item_save']?['direction'], 'reverse');
    expect(_posts['item_save']?['split'], isNull);
    await done(tester);
  });

  testWidgets('the balance shows who owes whom, and settling up records a payment', (tester) async {
    await _start(tester);
    expect(find.text('You owe SGD 20.00'), findsOneWidget);
    expect(find.textContaining('You pay Ben SGD 20.00'), findsOneWidget);
    expect(find.textContaining('Cat pays Ben SGD 20.00'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('settle-button')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('settle-button')));
    await settle(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('record-1-2')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('record-1-2')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('settle-confirm')));
    await settle(tester);
    expect(_posts['shared_settle'], containsPair('fromUserId', 1));
    expect(_posts['shared_settle'], containsPair('toUserId', 2));
    expect(_posts['shared_settle']?['amount'], 20);
    await done(tester);
  });

  testWidgets('split equally, by % and by exact amounts', (tester) async {
    await _start(tester);
    var c = await _openAdd(tester);
    expect(find.byKey(const ValueKey('split-equal')), findsOneWidget);
    // Equally, without Cat, paid by Ben.
    await tester.ensureVisible(find.byKey(const ValueKey('paid-by-2')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('paid-by-2')));
    c.toggleSplitMember(3);
    await settle(tester);
    unawaited(c.saveItem());
    await settle(tester);
    var body = _posts['item_save']!;
    expect(body['paidBy'], 2);
    expect(body['split'], {
      'mode': 'equal',
      'members': [{'userId': 1}, {'userId': 2}],
    });
    Get.back();
    await settle(tester);

    // Exact amounts that don't add up are refused.
    _posts.remove('item_save');
    c = await _openAdd(tester);
    c.selectSplitMode(SplitMode.exact);
    await settle(tester);
    c.splitValueOf(1).text = '10';
    c.splitValueOf(2).text = '20';
    c.splitValueOf(3).text = '20';
    await settle(tester);
    unawaited(c.saveItem());
    await settle(tester);
    expect(_posts['item_save'], isNull);
    c.splitValueOf(3).text = '30';
    await settle(tester);
    unawaited(c.saveItem());
    await settle(tester);
    body = _posts['item_save']!;
    expect(body['split'], {
      'mode': 'exact',
      'members': [
        {'userId': 1, 'value': 10.0},
        {'userId': 2, 'value': 20.0},
        {'userId': 3, 'value': 30.0},
      ],
    });
    await done(tester);
  });

  testWidgets('members sheet makes an invitation', (tester) async {
    await _start(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('members-button')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('members-button')));
    await settle(tester);
    expect(find.text('Ben'), findsWidgets);
    expect(find.byKey(const ValueKey('invite-button')), findsOneWidget);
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
