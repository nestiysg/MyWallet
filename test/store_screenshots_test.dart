// App Store screenshots of the real screens, with sample data from a fake
// nestiy.com.
//
//   flutter test test/store_screenshots_test.dart --update-goldens \
//     --dart-define=STORE_SHOTS=../store/raw
//
// Writes store/raw/{iphone,iphone-large,ipad}/NN-name.png (skipped without
// STORE_SHOTS). store/frame.py then adds the captions.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/intl.dart';
import 'package:my_wallet/api/api_client.dart';
import 'package:my_wallet/models/app_user.dart';
import 'package:my_wallet/modules/auth/services/auth_service.dart';
import 'package:my_wallet/modules/bank_mail/models/auto_transaction.dart';
import 'package:my_wallet/modules/bank_mail/services/bank_mail_service.dart';
import 'package:my_wallet/modules/finance/controllers/finance_controller.dart';
import 'package:my_wallet/modules/finance/models/finance_group_model.dart';
import 'package:my_wallet/modules/finance_items/controllers/add_finance_item_controller.dart';
import 'package:my_wallet/modules/home/controllers/nav_controller.dart';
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

const _out = String.fromEnvironment('STORE_SHOTS');

/// The devices App Store Connect asks for: (folder, logical size, pixel ratio, safe area).
const _devices = [
  ('iphone', Size(402, 874), 3.0, EdgeInsets.only(top: 62, bottom: 34)), // 6.3" → 1206 × 2622
  ('iphone-large', Size(440, 956), 3.0, EdgeInsets.only(top: 62, bottom: 34)), // 6.9" → 1320 × 2868
  ('ipad', Size(1032, 1376), 2.0, EdgeInsets.only(top: 24, bottom: 20)), // 13" → 2064 × 2752
];

/* ---------------- a fake nestiy.com with sample data ---------------- */

final _now = DateTime.now();
int _ms(DateTime d) => d.millisecondsSinceEpoch;

Map<String, dynamic> _group(String id, String name, String type, double limit, String reset, String icon, int order) => {
  'id': id, 'groupCode': 'FGR-$id', 'name': name, 'type': type, 'currency': 'SGD', 'limitAmount': limit,
  'resetFrequency': reset, 'iconId': icon, 'sortOrder': order,
  'createdAt': _ms(DateTime(_now.year, _now.month - 6, 1)), 'updatedAt': _ms(_now),
};

final _groups = [
  _group('groceries', 'Groceries', 'expenses', 600, 'monthly', 'groceries', 0),
  _group('dining', 'Dining out', 'expenses', 400, 'monthly', 'fastfood', 1),
  _group('shopping', 'Shopping', 'expenses', 300, 'monthly', 'shopping', 2),
  _group('transport', 'Transport', 'expenses', 250, 'monthly', 'transport', 3),
  _group('bills', 'Bills & utilities', 'expenses', 350, 'monthly', 'electricity', 4),
  _group('holiday', 'Holiday fund', 'expenses', 3000, 'yearly', 'travel', 5),
  _group('salary', 'Salary', 'income', 6500, 'monthly', 'income', 6),
  _group('freelance', 'Freelance', 'income', 1200, 'monthly', 'wallet', 7),
];

final _items = <Map<String, dynamic>>[];

void _item(String groupId, double amount, DateTime date, String note, {bool recurring = false}) {
  final g = _groups.firstWhere((g) => g['id'] == groupId);
  if (date.isAfter(_now)) return;
  _items.add({
    'id': 'it${_items.length}', 'itemCode': 'FTX-${1000 + _items.length}', 'type': g['type'], 'groupId': groupId,
    'groupCode': g['groupCode'], 'groupName': g['name'], 'currency': 'SGD', 'amount': amount, 'note': note,
    'date': _ms(date), 'isRecurring': recurring, 'recurringFrequency': recurring ? 'monthly' : null,
    'createdAt': _ms(date), 'updatedAt': _ms(date),
  });
}

void _sampleData() {
  if (_items.isNotEmpty) return;
  for (var m = -5; m <= 0; m++) {
    DateTime d(int day, [int h = 12]) => DateTime(_now.year, _now.month + m, day, h);
    final cur = m == 0;
    _item('salary', 6500, d(25, 9), 'Salary', recurring: true);
    _item('freelance', cur ? 650 : 400 + 80.0 * (m + 5), d(12, 18), 'Logo design project');
    _item('freelance', 350, d(20, 18), 'Website updates');
    _item('bills', 89.9, d(3, 8), 'Electricity');
    _item('bills', 45, d(5, 8), 'Phone plan', recurring: true);
    _item('bills', 59.9, d(8, 8), 'Home fibre');
    _item('bills', cur ? 118 : 96, d(15, 8), 'Water & gas');
    for (final (day, amt, note) in [(2, 86.4, 'Weekly market run'), (9, 112.3, 'Cold Storage'), (16, 94.7, 'FairPrice'), (23, cur ? 128.2 : 101.5, 'Weekly market run'), (24, 42.6, 'Bakery & fruit')]) {
      _item('groceries', amt, d(day, 17), note);
    }
    for (final (day, amt, note) in [(4, 38.5, 'Dining · ramen with Sam'), (7, 12.8, 'Drinks · coffee'), (11, 64, 'Dining · team lunch'), (14, 22.4, 'Drinks · bubble tea'), (18, cur ? 96 : 58, 'Dining · birthday dinner'), (21, 18.6, 'Dining · hawker'), (24, cur ? 118 : 42, 'Dining · family brunch'), (25, 8.9, 'Drinks · coffee')]) {
      _item('dining', amt.toDouble(), d(day, 13), note);
    }
    for (final (day, amt, note) in [(6, 64.9, 'Shopping · running shoes'), (13, cur ? 189 : 49.5, 'Shopping · new headphones'), (22, cur ? 88 : 35, 'Baby · nappies & wipes')]) {
      _item('shopping', amt.toDouble(), d(day, 15), note);
    }
    for (var day = 1; day <= 26; day += 3) {
      _item('transport', 6.4 + day % 4, d(day, 8), day % 2 == 0 ? 'Transport · MRT' : 'Transport · Grab');
    }
    if (m == -2) _item('holiday', 1240, d(10), 'Flights to Tokyo');
    if (m == -1) _item('holiday', 560, d(18), 'Hotel deposit');
  }
}

final _rules = [
  {
    'id': 'r1', 'groupId': 'bills', 'groupCode': 'FGR-bills', 'groupName': 'Bills & utilities', 'type': 'expenses', 'currency': 'SGD',
    'amount': 45, 'note': 'Phone plan', 'frequency': 'monthly', 'nextRunDate': _ms(DateTime(_now.year, _now.month + 1, 5, 8)), 'active': true,
  },
  {
    'id': 'r2', 'groupId': 'salary', 'groupCode': 'FGR-salary', 'groupName': 'Salary', 'type': 'income', 'currency': 'SGD',
    'amount': 6500, 'note': 'Salary', 'frequency': 'monthly', 'nextRunDate': _ms(DateTime(_now.year, _now.month + 1, 25, 9)), 'active': true,
  },
];

Future<http.Response> _server(http.Request req) async {
  _sampleData();
  final q = req.url.queryParameters;
  final endpoint = req.url.pathSegments.last.replaceAll('.php', '');
  final action = q['action'];
  int? ms(String k) => q[k] == null ? null : int.parse(q[k]!);
  Iterable<Map<String, dynamic>> between(int? start, int? end) =>
      _items.where((i) => (start == null || i['date'] >= start) && (end == null || i['date'] <= end));
  Map<String, dynamic> body = {'ok': true};
  if (endpoint == 'auth') {
    body = {'ok': true, 'user': _user};
  } else if (action == 'groups') {
    body = {'ok': true, 'groups': _groups};
  } else if (action == 'summary') {
    final spent = <String, double>{};
    for (final i in between(ms('start'), ms('end'))) {
      spent[i['groupId']] = (spent[i['groupId']] ?? 0) + (i['amount'] as num);
    }
    body = {'ok': true, 'spent': spent, 'upcoming': {}, 'rules': _rules};
  } else if (action == 'items') {
    final list = between(ms('start'), ms('end')).where((i) => i['groupId'] == q['groupId']).toList()
      ..sort((a, b) => (b['date'] as int).compareTo(a['date'] as int));
    final offset = int.parse(q['offset'] ?? '0'), limit = int.parse(q['limit'] ?? '20');
    body = {
      'ok': true,
      'items': list.skip(offset).take(limit).toList(),
      'total': list.fold<double>(0, (t, i) => t + (i['amount'] as num)),
      'count': list.length,
    };
  } else if (action == 'daily') {
    final days = <String, List<double>>{};
    for (final i in between(ms('start'), ms('end'))) {
      final key = DateFormat('yyyy-MM-dd').format(DateTime.fromMillisecondsSinceEpoch(i['date']));
      final v = days.putIfAbsent(key, () => [0, 0]);
      v[i['type'] == 'income' ? 0 : 1] += (i['amount'] as num).toDouble();
    }
    body = {'ok': true, 'days': days};
  } else if (action == 'upcoming') {
    body = {'ok': true, 'items': []};
  } else if (action == 'rules') {
    body = {'ok': true, 'rules': _rules};
  } else if (action == 'plan') {
    body = {
      'ok': true,
      'plan': {
        'id': 'free', 'name': 'Free', 'paid': false, 'unlimited': false,
        'limits': {'walletRecurring': 1, 'walletPerDay': 5, 'walletAutoPerMonth': 10},
        'usage': {'wallet': {'today': 3, 'autoThisMonth': 4, 'recurring': {'expenses': 1, 'income': 1}}},
      },
    };
  } else if (action == 'plans') {
    const pro = {'walletRecurring': null, 'walletPerDay': null, 'walletAutoPerMonth': null, 'active': true};
    body = {
      'ok': true,
      'free': {'walletRecurring': 1, 'walletPerDay': 5, 'walletAutoPerMonth': 10},
      'plans': [{'id': 'pro-monthly', ...pro}, {'id': 'pro-yearly', ...pro}],
    };
  }
  return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});
}

/// The App Store's subscriptions, as a person in Singapore sees them.
class _SampleStore implements ProStore {
  @override
  Future<List<StoreProduct>> products(Set<String> ids) async => const [
    StoreProduct('com.nestiy.mywallet.pro.monthly', 'Nestiy Pro Monthly', r'S$4.98'),
    StoreProduct('com.nestiy.mywallet.pro.yearly', 'Nestiy Pro Yearly', r'S$48.98'),
  ];
  @override
  Stream<List<StorePurchase>> get purchases => const Stream.empty();
  @override
  Future<bool> buy(String productId, {required String accountToken}) async => false;
  @override
  Future<void> restore() async {}
  @override
  Future<void> finish(StorePurchase p) async {}
}

final _user = {'id': 1, 'email': 'ann@example.com', 'name': 'Ann Lee', 'role': 'user', 'country': 'SG'};

/* ---------------- capture ---------------- */

Future<void> _loadFonts() async {
  final manrope = FontLoader('Manrope');
  for (final w in ['ExtraLight', 'Light', 'Regular', 'Medium', 'SemiBold', 'Bold']) {
    manrope.addFont(Future.value(ByteData.sublistView(File('assets/fonts/Manrope-$w.ttf').readAsBytesSync())));
  }
  await manrope.load();
  final root = Platform.environment['FLUTTER_ROOT'] ?? File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.path;
  final icons = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())))).load();
  }
}

void main() {
  setUpAll(_loadFonts);

  for (final (folder, size, dpr, safe) in _devices) {
    group(folder, skip: _out.isEmpty, () {
      Future<void> start(WidgetTester tester, {bool dark = false}) async {
        Get.reset();
        SharedPreferences.setMockInitialValues({
          'theme_mode': dark ? 'dark' : 'light',
          'nestiy_tour_seen': true,
          'nestiy_tips_dismissed': ['finance_groups', 'income_groups', 'finance_items', 'add_finance_item'],
        });
        tester.view.physicalSize = size * dpr;
        tester.view.devicePixelRatio = dpr;
        tester.view.padding = FakeViewPadding(top: safe.top * dpr, bottom: safe.bottom * dpr);
        tester.view.viewPadding = FakeViewPadding(top: safe.top * dpr, bottom: safe.bottom * dpr);
        addTearDown(tester.view.reset);

        await Get.putAsync(() => StorageService().init(), permanent: true);
        Get.put(ThemeService().init(), permanent: true);
        Get.put(TipsService().init(), permanent: true);
        final api = Get.put(ApiClient(httpClient: MockClient(_server)), permanent: true)..token = 't';
        final auth = Get.put(AuthService(api), permanent: true);
        auth.user.value = AppUser.fromJson(_user);
        debugInAppPurchaseAvailable = true;
        Get.put(ProService(store: _SampleStore()).init(), permanent: true);
        Get.put(DataChangeService(), permanent: true);
        Get.put(BudgetAlertService(), permanent: true);
        final bank = Get.put(BankMailService(), permanent: true);
        bank
          ..enabled.value = true
          ..email.value = 'ann@example.com'
          ..host.value = 'imap.gmail.com'
          ..senders.assignAll(['alerts@mybank.com'])
          ..hasPassword.value = true
          ..lastChecked.value = _now.subtract(const Duration(minutes: 2))
          ..pending.assignAll([
            AutoTransaction(
              id: 'a1', amount: 24.6, isIncome: false, currency: 'SGD', merchant: 'COLD STORAGE',
              date: _now.subtract(const Duration(hours: 1)), sender: 'alerts@mybank.com', subject: 'Card transaction alert',
              snippet: 'A transaction of SGD 24.60 was made with your card ending 1234 at COLD STORAGE.',
            ),
            AutoTransaction(
              id: 'a2', amount: 18.9, isIncome: false, currency: 'SGD', merchant: 'GRAB',
              date: _now.subtract(const Duration(hours: 5)), sender: 'alerts@mybank.com', subject: 'Card transaction alert',
              snippet: 'A transaction of SGD 18.90 was made with your card ending 1234 at GRAB.',
            ),
            AutoTransaction(
              id: 'a3', amount: 350, isIncome: true, currency: 'SGD', merchant: 'STUDIO PIXEL PTE LTD',
              date: _now.subtract(const Duration(days: 1)), sender: 'alerts@mybank.com', subject: 'You have received money',
              snippet: 'SGD 350.00 has been credited to your account from STUDIO PIXEL PTE LTD.',
            ),
          ]);

        await tester.pumpWidget(
          GetMaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            getPages: AppPages.routes,
            initialRoute: Routes.HOME,
            // Nothing transparent in the capture.
            builder: (context, child) => ColoredBox(color: AppTheme.backgroundColor, child: child),
          ),
        );
        await settle(tester);
      }

      Future<void> shot(WidgetTester tester, String name) async {
        await tester.runAsync(() async {
          for (final e in tester.allElements.where((e) => e.widget is Image).toList()) {
            await precacheImage((e.widget as Image).image, e);
          }
          await Future<void>.delayed(const Duration(milliseconds: 200));
        });
        await settle(tester);
        await expectLater(find.byType(GetMaterialApp), matchesGoldenFile('$_out/$folder/$name.png'));
      }

      testWidgets('01 home', (tester) async {
        await start(tester);
        await shot(tester, '01-home');
      });

      testWidgets('02 expenses', (tester) async {
        await start(tester);
        Get.find<NavController>().changePage(NavController.expensesTab);
        await settle(tester);
        await shot(tester, '02-expenses');
      });

      testWidgets('03 group', (tester) async {
        await start(tester);
        Get.toNamed(Routes.financeItems('dining', 'Dining out'));
        await settle(tester);
        await shot(tester, '03-group');
      });

      testWidgets('04 add expense', (tester) async {
        await start(tester);
        Get.find<NavController>().changePage(NavController.expensesTab);
        await settle(tester);
        Get.toNamed(Routes.ADD_FINANCE_ITEM, arguments: {'type': FinanceGroupType.expenses});
        await settle(tester);
        final c = Get.find<AddFinanceItemController>();
        c.amountController.text = '42.80';
        c.noteController.text = 'Dining · team lunch';
        c.onGroupChanged(c.groups.firstWhere((g) => g.id == 'dining'));
        await settle(tester);
        await shot(tester, '04-add-expense');
      });

      testWidgets('05 automatic transactions', (tester) async {
        await start(tester);
        Get.toNamed(Routes.AUTO_TRANSACTIONS);
        await settle(tester);
        await shot(tester, '05-automatic');
      });

      testWidgets('06 income', (tester) async {
        await start(tester);
        Get.find<NavController>().changePage(NavController.incomeTab);
        await settle(tester);
        await shot(tester, '06-income');
      });

      testWidgets('07 yearly', (tester) async {
        await start(tester);
        await Get.find<FinanceController>().selectPeriod(FinancePeriod.yearly);
        await settle(tester);
        await shot(tester, '07-yearly');
      });

      testWidgets('08 dark', (tester) async {
        await start(tester, dark: true);
        await shot(tester, '08-dark');
      });

      testWidgets('09 nestiy pro', (tester) async {
        await start(tester);
        Get.toNamed(Routes.PRO);
        await settle(tester);
        await shot(tester, '09-pro');
        // For App Review (each subscription needs a screenshot of where it's sold): scrolled
        // to the Subscribe button and the renewal terms; not framed (store/review/).
        final list = tester.state<ScrollableState>(find.byType(Scrollable).last);
        list.position.jumpTo(list.position.maxScrollExtent);
        await settle(tester);
        await shot(tester, 'review-pro');
      });
    });
  }
}

/// Lets requests answer and screens draw. Not pumpAndSettle: Nestiy
/// floats forever.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}
