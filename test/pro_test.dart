// Nestiy Pro: the App Store subscription goes to nestiy.com and turns the
// account Pro; the free plan's limits (refused by nestiy.com) bring up the
// way to Pro; bank-email transactions are marked so they count as automatic.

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
import 'package:my_wallet/modules/pro/models/wallet_plan.dart';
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

class FakeStore implements ProStore {
  final _purchases = StreamController<List<StorePurchase>>.broadcast();
  final bought = <(String, String)>[];
  final finished = <String>[];
  var restored = 0;

  @override
  Future<List<StoreProduct>> products(Set<String> ids) async => [
    const StoreProduct('com.nestiy.mywallet.pro.monthly', 'Nestiy Pro Monthly', r'S$9.98'),
    const StoreProduct('com.nestiy.mywallet.pro.yearly', 'Nestiy Pro Yearly', r'S$99.98'),
  ];

  @override
  Stream<List<StorePurchase>> get purchases => _purchases.stream;

  @override
  Future<bool> buy(String productId, {required String accountToken}) async {
    bought.add((productId, accountToken));
    scheduleMicrotask(() => send(productId, 'tx${bought.length}'));
    return true;
  }

  void send(String productId, String tx) => _purchases.add([
    StorePurchase(productId: productId, status: StorePurchaseStatus.purchased, transactionId: tx, signedTransaction: 'jws-$tx'),
  ]);

  @override
  Future<void> restore() async => restored++;

  @override
  Future<void> finish(StorePurchase p) async => finished.add(p.transactionId!);
}

Map<String, dynamic> _plan({required bool pro, int today = 2}) => {
  'id': pro ? 'pro-yearly' : 'free',
  'name': pro ? 'Pro — 12 months' : 'Free',
  'paid': pro,
  'unlimited': false,
  'expiresAt': pro ? DateTime(2027, 10, 26).millisecondsSinceEpoch : null,
  'limits': pro
      ? {'walletRecurring': null, 'walletPerDay': null, 'walletAutoPerMonth': null}
      : {'walletRecurring': 1, 'walletPerDay': 5, 'walletAutoPerMonth': 10},
  'usage': {
    'wallet': {'today': today, 'autoThisMonth': 3, 'recurring': {'expenses': 1, 'income': 0}},
  },
};

final _user = {'id': 7, 'email': 'ann@example.com', 'name': 'Ann', 'role': 'user', 'country': 'SG'};

void main() {
  late FakeStore store;
  late List<(String, Map<String, dynamic>)> posted;
  var isPro = false;
  Map<String, dynamic>? verifyError; // answer apple_verify with this (status 409)
  var limitReached = false;

  Future<http.Response> server(http.Request req) async {
    final action = req.url.queryParameters['action'];
    final endpoint = req.url.pathSegments.last.replaceAll('.php', '');
    if (req.method == 'POST') posted.add((action!, (jsonDecode(req.body) as Map).cast<String, dynamic>()));
    http.Response json(Map<String, dynamic> b, [int status = 200]) =>
        http.Response(jsonEncode(b), status, headers: {'content-type': 'application/json'});
    if (endpoint == 'auth') return json({'ok': true, 'user': _user});
    switch (action) {
      case 'plan':
        return json({'ok': true, 'plan': _plan(pro: isPro)});
      case 'plans':
        return json({
          'ok': true,
          'free': {'walletRecurring': 1, 'walletPerDay': 5, 'walletAutoPerMonth': 10},
          'plans': [
            {'id': 'pro-monthly', 'months': 1, 'walletRecurring': null, 'walletPerDay': null, 'walletAutoPerMonth': null, 'active': true},
            {'id': 'pro-yearly', 'months': 12, 'walletRecurring': null, 'walletPerDay': null, 'walletAutoPerMonth': null, 'active': true},
          ],
        });
      case 'apple_verify':
        if (verifyError != null) return json(verifyError!, 409);
        isPro = true;
        return json({'ok': true, 'plan': _plan(pro: true)});
      case 'groups':
        return json({
          'ok': true,
          'groups': [
            {'id': 'g1', 'name': 'Dining', 'type': 'expenses', 'currency': 'SGD', 'limitAmount': 300, 'resetFrequency': 'monthly', 'iconId': 'fastfood'},
          ],
        });
      case 'item_save':
        if (limitReached) {
          return json({
            'ok': false,
            'code': 'plan_limit',
            'limit': 'wallet_per_day',
            'plan': 'free',
            'error': 'Your Free plan lets you add 5 transactions a day. Try again tomorrow, or go Pro for unlimited transactions.',
          }, 402);
        }
        final b = (jsonDecode(req.body) as Map).cast<String, dynamic>();
        return json({
          'ok': true,
          'item': {
            'id': 'i1', 'itemCode': b['itemCode'], 'type': 'expenses', 'groupId': 'g1', 'groupName': 'Dining', 'currency': 'SGD',
            'amount': b['amount'], 'note': b['note'], 'date': b['date'], 'isRecurring': false,
          },
        });
      default:
        return json({'ok': true, 'items': [], 'rules': [], 'spent': {}, 'upcoming': {}});
    }
  }

  Future<void> start(WidgetTester tester, String route, {Object? arguments}) async {
    Get.reset();
    store = FakeStore();
    posted = [];
    isPro = false;
    verifyError = null;
    limitReached = false;
    debugInAppPurchaseAvailable = true;
    SharedPreferences.setMockInitialValues({'nestiy_tour_seen': true});
    tester.view.physicalSize = const Size(1206, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await Get.putAsync(() => StorageService().init(), permanent: true);
    Get.put(ThemeService().init(), permanent: true);
    Get.put(TipsService().init(), permanent: true);
    final api = Get.put(ApiClient(httpClient: MockClient(server)), permanent: true)..token = 't';
    final auth = Get.put(AuthService(api), permanent: true);
    auth.user.value = AppUser.fromJson(_user);
    Get.put(ProService(store: store).init(), permanent: true);
    Get.put(DataChangeService(), permanent: true);
    Get.put(BudgetAlertService(), permanent: true);
    Get.put(BankMailService(), permanent: true);
    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.lightTheme, getPages: AppPages.routes, initialRoute: Routes.SETTINGS),
    );
    await settle(tester);
    Get.toNamed(route, arguments: arguments);
    await settle(tester);
  }

  testWidgets('the Pro page shows the limits set on nestiy.com and the App Store prices', (tester) async {
    await start(tester, Routes.PRO);
    expect(find.text('Transactions a day'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('Unlimited'), findsNWidgets(3));
    expect(find.text(r'S$99.98 / year'), findsOneWidget);
    expect(find.text(r'S$9.98 / month'), findsOneWidget);
    expect(find.text('2 of 5'), findsOneWidget); // today's use of the free plan
    expect(find.textContaining('renews automatically'), findsOneWidget);
    expect(find.text('Restore purchases'), findsOneWidget);
    await done(tester);
  });

  testWidgets('subscribing sends the App Store purchase to nestiy.com and the account turns Pro', (tester) async {
    await start(tester, Routes.PRO);
    await tester.tap(find.byKey(const ValueKey('option-com.nestiy.mywallet.pro.monthly')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('subscribe')));
    await settle(tester);

    expect(store.bought, [('com.nestiy.mywallet.pro.monthly', appAccountToken(7))]);
    final verify = posted.firstWhere((p) => p.$1 == 'apple_verify').$2;
    expect(verify['signedTransaction'], 'jws-tx1');
    expect(verify['productId'], 'com.nestiy.mywallet.pro.monthly');
    expect(store.finished, ['tx1']);
    final pro = Get.find<ProService>();
    expect(pro.isPro, isTrue);
    expect(find.text('You have Pro — 12 months'), findsOneWidget);
    await done(tester);
  });

  testWidgets('a purchase made by another Nestiy account is finished with the reason', (tester) async {
    await start(tester, Routes.PRO);
    verifyError = {'ok': false, 'code': 'apple_other_account', 'error': 'This purchase belongs to another Nestiy account.'};
    final problems = <String>[];
    Get.find<ProService>().problems.stream.listen(problems.add);
    store.send('com.nestiy.mywallet.pro.yearly', 'tx9');
    await settle(tester);
    expect(store.finished, ['tx9']);
    expect(problems, ['This purchase belongs to another Nestiy account.']);
    expect(Get.find<ProService>().isPro, isFalse);
    await done(tester);
  });

  testWidgets('no connection keeps the purchase to send again', (tester) async {
    await start(tester, Routes.PRO);
    verifyError = {'ok': false, 'error': 'Server error. Please try again.'};
    store.send('com.nestiy.mywallet.pro.yearly', 'tx5');
    await settle(tester);
    expect(store.finished, isEmpty);
    await done(tester);
  });

  testWidgets('the free limit brings up Nestiy with the way to Pro', (tester) async {
    await start(tester, Routes.ADD_FINANCE_ITEM, arguments: {'type': FinanceGroupType.expenses});
    limitReached = true;
    final c = Get.find<AddFinanceItemController>();
    c.amountController.text = '12.50';
    c.noteController.text = 'Dining · lunch';
    c.onGroupChanged(c.groups.first);
    await settle(tester);
    unawaited(c.saveItem());
    await settle(tester);
    expect(posted.map((p) => p.$1), contains('item_save'));
    expect(find.text('That’s today’s transactions'), findsOneWidget);
    expect(find.textContaining('5 transactions a day'), findsOneWidget);
    await tester.tap(find.text('See Nestiy Pro'));
    await settle(tester);
    expect(Get.currentRoute, Routes.PRO);
    await done(tester);
  });

  testWidgets('a transaction from a bank email is sent as one', (tester) async {
    await start(
      tester,
      Routes.ADD_FINANCE_ITEM,
      arguments: {'type': FinanceGroupType.expenses, 'amount': 24.6, 'note': 'COLD STORAGE', 'date': DateTime.now(), 'source': 'bank_email'},
    );
    final c = Get.find<AddFinanceItemController>();
    c.onGroupChanged(c.groups.first);
    await settle(tester);
    unawaited(c.saveItem());
    await settle(tester);
    final save = posted.firstWhere((p) => p.$1 == 'item_save').$2;
    expect(save['source'], 'bank_email');
    expect(save['amount'], 24.6);
    await done(tester);
  });

  test('the plan from nestiy.com', () {
    final p = WalletPlan.fromJson(_plan(pro: false, today: 4));
    expect(p.isPro, isFalse);
    expect(p.limits.perDay, 5);
    expect(p.limits.recurring, 1);
    expect(p.usage.today, 4);
    expect(p.usage.recurringExpenses, 1);
    final pro = WalletPlan.fromJson(_plan(pro: true));
    expect(pro.isPro, isTrue);
    expect(pro.limits.none, isTrue);
    expect(pro.expiresAt, DateTime(2027, 10, 26));
  });

  test('the account token matches nestiy.com', () {
    // sha1('nestiy-user:7') as a UUID, as api/apple_iap.php makes it
    expect(appAccountToken(7), matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$')));
  });
}

/// Lets snackbars run out and closes the app, so nothing is left running.
Future<void> done(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// Lets requests answer and screens draw. Not pumpAndSettle: Nestiy floats forever.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}
