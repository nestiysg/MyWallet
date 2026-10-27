// Status messages ("Item added successfully") appear in the "Tip from Nestiy"
// card for a moment, with Nestiy, instead of a banner over the title.
//
// Pictures: flutter test test/status_message_test.dart --update-goldens --dart-define=STATUS_SHOTS=<folder>

import 'dart:async';
import 'dart:convert';
import 'dart:io';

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
import 'package:my_wallet/modules/pro/services/pro_service.dart';
import 'package:my_wallet/routes/app_pages.dart';
import 'package:my_wallet/routes/app_routes.dart';
import 'package:my_wallet/shared/services/budget_alert_service.dart';
import 'package:my_wallet/shared/services/data_change_service.dart';
import 'package:my_wallet/shared/services/status_service.dart';
import 'package:my_wallet/shared/services/storage_service.dart';
import 'package:my_wallet/shared/services/theme_service.dart';
import 'package:my_wallet/shared/services/tips_service.dart';
import 'package:my_wallet/shared/widgets/custom_snackbar.dart';
import 'package:my_wallet/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _shots = String.fromEnvironment('STATUS_SHOTS');

final _now = DateTime.now();
final _group = {
  'id': 'g1', 'name': 'SG Life', 'type': 'expenses', 'currency': 'SGD', 'limitAmount': 800, 'resetFrequency': 'monthly',
  'iconId': 'shopping', 'createdAt': _now.millisecondsSinceEpoch, 'updatedAt': _now.millisecondsSinceEpoch,
};
var _saved = 0;

Future<http.Response> _server(http.Request req) async {
  final q = req.url.queryParameters;
  http.Response json(Map<String, dynamic> b) =>
      http.Response(jsonEncode(b), 200, headers: {'content-type': 'application/json'});
  if (req.url.path.endsWith('auth.php')) return json({'ok': true, 'user': _user});
  switch (q['action']) {
    case 'groups':
      return json({'ok': true, 'groups': [_group]});
    case 'group':
      return json({'ok': true, 'group': _group});
    case 'item_save':
      _saved++;
      final b = (jsonDecode(req.body) as Map).cast<String, dynamic>();
      return json({
        'ok': true,
        'item': {
          'id': 'i1', 'itemCode': b['itemCode'], 'type': 'expenses', 'groupId': 'g1', 'groupName': 'SG Life',
          'currency': 'SGD', 'amount': b['amount'], 'note': b['note'], 'date': b['date'], 'isRecurring': false,
        },
      });
    default:
      return json({'ok': true, 'items': [], 'total': 0, 'count': 0, 'rules': [], 'spent': {}, 'upcoming': {}});
  }
}

final _user = {'id': 1, 'email': 'ann@example.com', 'name': 'Ann', 'role': 'user', 'country': 'SG'};

Future<void> _fonts() async {
  final manrope = FontLoader('Manrope');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    final f = File('assets/fonts/Manrope-$w.ttf');
    if (f.existsSync()) manrope.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
  }
  await manrope.load();
  final root = Platform.environment['FLUTTER_ROOT'] ?? File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.path;
  final icons = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())))).load();
  }
}

Future<void> _start(WidgetTester tester, {Map<String, Object> prefs = const {}}) async {
  Get.reset();
  _saved = 0;
  SharedPreferences.setMockInitialValues({'nestiy_tour_seen': true, ...prefs});
  tester.view.physicalSize = const Size(1206, 2622);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await Get.putAsync(() => StorageService().init(), permanent: true);
  Get.put(ThemeService().init(), permanent: true);
  Get.put(TipsService().init(), permanent: true);
  Get.put(StatusService(), permanent: true);
  final api = Get.put(ApiClient(httpClient: MockClient(_server)), permanent: true)..token = 't';
  Get.put(AuthService(api), permanent: true).user.value = AppUser.fromJson(_user);
  Get.put(ProService(store: null).init(), permanent: true);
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
  Get.toNamed(Routes.financeItems('g1', 'SG Life'));
  await settle(tester);
}

Future<void> _addItem(WidgetTester tester) async {
  Get.toNamed(Routes.ADD_FINANCE_ITEM, arguments: {'groupId': 'g1', 'type': _group['type']});
  await settle(tester);
  final c = Get.find<AddFinanceItemController>();
  c.amountController.text = '12.50';
  c.noteController.text = 'Lunch';
  c.onGroupChanged(c.groups.first);
  await settle(tester);
  unawaited(c.saveItem());
  await settle(tester);
}

void main() {
  setUpAll(_fonts);

  testWidgets('a saved item is announced in the tip card, then the tip comes back', (tester) async {
    await _start(tester);
    expect(find.text('Tip from Nestiy'), findsOneWidget);
    await _addItem(tester);
    expect(_saved, 1);
    expect(Get.currentRoute, startsWith('/home/finance-items/g1'));
    expect(find.text('Item added successfully'), findsOneWidget);
    expect(find.text('Done!'), findsOneWidget);
    expect(find.text('Tip from Nestiy'), findsNothing);
    expect(find.byType(GetSnackBar), findsNothing); // no banner over the title
    if (_shots.isNotEmpty) await expectLater(find.byType(GetMaterialApp), matchesGoldenFile('$_shots/status-success.png'));

    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await settle(tester);
    expect(find.text('Item added successfully'), findsNothing);
    expect(find.text('Tip from Nestiy'), findsOneWidget);
    await done(tester);
  });

  testWidgets('also when the tip was closed for good', (tester) async {
    await _start(tester, prefs: {'nestiy_tips_dismissed': ['finance_items']});
    expect(find.text('Tip from Nestiy'), findsNothing);
    await _addItem(tester);
    expect(find.text('Item added successfully'), findsOneWidget);
    expect(find.byType(GetSnackBar), findsNothing);
    await done(tester);
  });

  testWidgets('a problem shows Nestiy saying oops', (tester) async {
    await _start(tester);
    customSnackBar(text: 'Failed to load items.', type: SnackBarType.error);
    await settle(tester);
    expect(find.text('Oops'), findsOneWidget);
    expect(find.text('Failed to load items.'), findsOneWidget);
    if (_shots.isNotEmpty) await expectLater(find.byType(GetMaterialApp), matchesGoldenFile('$_shots/status-error.png'));
    await done(tester);
  });

  testWidgets('a screen without a tip card gets the banner at the bottom', (tester) async {
    await _start(tester);
    Get.back();
    await settle(tester);
    customSnackBar(text: 'Saved.');
    await settle(tester);
    expect(find.byType(GetSnackBar), findsOneWidget);
    expect(tester.getTopLeft(find.byType(GetSnackBar)).dy, greaterThan(400));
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
