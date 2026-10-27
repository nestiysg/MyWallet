import 'dart:convert';
import 'dart:ui' show PlatformDispatcher;

import 'package:get/get.dart';

import '../../api/api_client.dart';
import '../../modules/auth/services/auth_service.dart';
import 'storage_service.dart';

/// A national public holiday.
class Holiday {
  const Holiday(this.date, this.name);
  final DateTime date;
  final String name;
}

/// Public holidays of the person's country, for the date picker. nestiy.com
/// serves them without sign-in (`calendar.php?action=holidays`, from
/// Nager.Date); each year is kept on the phone for 30 days.
class HolidayService extends GetxService {
  static const _keep = Duration(days: 30);

  final _years = <String, Map<DateTime, Holiday>>{};
  final _loading = <String, Future<Map<DateTime, Holiday>>>{};

  /// The account's country, else the phone's region, else Singapore.
  String get country {
    final c = Get.isRegistered<AuthService>() ? Get.find<AuthService>().user.value?.country ?? '' : '';
    if (RegExp(r'^[A-Za-z]{2}$').hasMatch(c)) return c.toUpperCase();
    final region = PlatformDispatcher.instance.locale.countryCode ?? '';
    return RegExp(r'^[A-Za-z]{2}$').hasMatch(region) ? region.toUpperCase() : 'SG';
  }

  /// Holidays already loaded for [year] (empty if not loaded yet).
  Map<DateTime, Holiday> loaded(int year) => _years['$country|$year'] ?? const {};

  /// The holidays of [year], by day. Empty if they can't be loaded (offline,
  /// a country nestiy.com doesn't know); the picker works without them.
  Future<Map<DateTime, Holiday>> forYear(int year) {
    final key = '$country|$year';
    if (_years[key] case final y?) return Future.value(y);
    return _loading[key] ??= _load(key, year).whenComplete(() {
      _loading.remove(key); // a block: returning the removed future would make this one wait for itself
    });
  }

  Future<Map<DateTime, Holiday>> _load(String key, int year) async {
    final storage = Get.isRegistered<StorageService>() ? Get.find<StorageService>() : null;
    final storeKey = 'holidays_$key';
    try {
      final saved = storage?.getString(storeKey);
      if (saved != null) {
        final j = jsonDecode(saved) as Map<String, dynamic>;
        final at = DateTime.fromMillisecondsSinceEpoch((j['at'] as num).toInt());
        if (DateTime.now().difference(at) < _keep) return _years[key] = _parse(j['holidays']);
      }
    } catch (_) {
      // a broken copy: load again
    }
    try {
      final r = await Get.find<ApiClient>().get(
        'calendar',
        'holidays',
        query: {'country': key.split('|').first, 'year': '$year'},
      );
      final days = _parse(r['holidays']);
      _years[key] = days;
      storage?.setString(storeKey, jsonEncode({'at': DateTime.now().millisecondsSinceEpoch, 'holidays': r['holidays']}));
      return days;
    } catch (_) {
      return const {};
    }
  }

  static Map<DateTime, Holiday> _parse(dynamic list) {
    final out = <DateTime, Holiday>{};
    for (final h in (list is List ? list : const [])) {
      if (h is! Map) continue;
      final d = DateTime.tryParse('${h['date']}');
      final name = '${h['name'] ?? ''}'.trim();
      if (d == null || name.isEmpty) continue;
      final day = DateTime(d.year, d.month, d.day);
      // two holidays on one day: show both names
      out[day] = out[day] == null ? Holiday(day, name) : Holiday(day, '${out[day]!.name} · $name');
    }
    return out;
  }
}
