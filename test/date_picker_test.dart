// The date picker: clear month arrows and buttons, and the country's public
// holidays (from nestiy.com) marked with their names.
//
// Pictures for a look: flutter test test/date_picker_test.dart --update-goldens --dart-define=PICKER_SHOTS=<folder>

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
import 'package:my_wallet/shared/services/holiday_service.dart';
import 'package:my_wallet/shared/services/storage_service.dart';
import 'package:my_wallet/shared/widgets/nestiy_date_picker.dart';
import 'package:my_wallet/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _shots = String.fromEnvironment('PICKER_SHOTS');

final _asked = <String>[];
DateTime? _picked;
var _closed = false;

Future<http.Response> _server(http.Request req) async {
  final q = req.url.queryParameters;
  _asked.add('${q['action']} ${q['country']} ${q['year']}');
  final holidays = {
    '2026': [
      {'date': '2026-11-08', 'name': 'Deepavali', 'local': 'Deepavali'},
      {'date': '2026-12-25', 'name': 'Christmas Day', 'local': 'Christmas Day'},
    ],
    '2027': [
      {'date': '2027-01-01', 'name': "New Year's Day", 'local': "New Year's Day"},
    ],
  }[q['year']];
  if (q['country'] != 'SG') return http.Response(jsonEncode({'ok': true, 'holidays': []}), 200);
  return http.Response(
    jsonEncode({'ok': true, 'country': q['country'], 'year': q['year'], 'holidays': holidays ?? []}),
    200,
    headers: {'content-type': 'application/json'},
  );
}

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

void main() {
  setUpAll(_fonts);

  Future<void> Function() open(WidgetTester tester, {bool dark = false, String country = 'SG'}) {
    Get.reset();
    _asked.clear();
    _picked = null;
    _closed = false;
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1206, 2622);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    return () async {
      await Get.putAsync(() => StorageService().init(), permanent: true);
      final api = Get.put(ApiClient(httpClient: MockClient(_server)), permanent: true);
      Get.put(AuthService(api), permanent: true).user.value = AppUser.fromJson({
        'id': 1, 'email': 'a@b.c', 'name': 'Ann', 'role': 'user', 'country': country,
      });
      Get.put(HolidayService(), permanent: true);
      AppTheme.isDark = dark;
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async {
                    _picked = await showNestiyDatePicker(
                      context: context,
                      initialDate: DateTime(2026, 12, 10, 15, 30),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    _closed = true;
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await settle(tester);
    };
  }

  testWidgets('shows the country’s holidays with their names and returns the chosen day', (tester) async {
    await open(tester)();
    expect(_asked, containsAll(['holidays SG 2026', 'holidays SG 2027'])); // December: next year too
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('Christmas Day'), findsOneWidget); // in the month's list
    await tester.tap(find.byKey(const ValueKey('day-25')));
    await settle(tester);
    expect(find.text('Fri, 25 Dec 2026'), findsOneWidget);
    expect(find.text('Christmas Day'), findsNWidgets(2)); // the chip too
    if (_shots.isNotEmpty) await expectLater(find.byType(Dialog), matchesGoldenFile('$_shots/picker-light.png'));

    await tester.tap(find.byKey(const ValueKey('next-month')));
    await settle(tester);
    expect(find.text('January 2027'), findsOneWidget);
    expect(find.text("New Year's Day"), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('date-ok')));
    await settle(tester);
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('OK returns the chosen day, Cancel returns nothing', (tester) async {
    await open(tester)();
    await tester.tap(find.byKey(const ValueKey('day-3')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('date-ok')));
    await settle(tester);
    expect(_closed, isTrue);
    expect(_picked, DateTime(2026, 12, 3));

    await tester.tap(find.text('open'));
    await settle(tester);
    _closed = false;
    await tester.tap(find.byKey(const ValueKey('day-9')));
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(_closed, isTrue);
    expect(_picked, isNull);
  });

  testWidgets('dark theme', (tester) async {
    await open(tester, dark: true)();
    await tester.tap(find.byKey(const ValueKey('day-25')));
    await settle(tester);
    if (_shots.isNotEmpty) await expectLater(find.byType(Dialog), matchesGoldenFile('$_shots/picker-dark.png'));
    AppTheme.isDark = false;
  });

  testWidgets('no holidays (offline or unknown country): the picker still works', (tester) async {
    await open(tester, country: 'XX')();
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('Christmas Day'), findsNothing);
  });
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}
