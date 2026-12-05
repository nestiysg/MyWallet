import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../api/api_client.dart';
import '../../modules/auth/services/auth_service.dart';
import '../../modules/bank_mail/services/bank_mail_service.dart';
import '../../modules/finance/controllers/finance_controller.dart';
import 'budget_alert_service.dart';
import 'theme_service.dart';
import 'tips_service.dart';
import 'storage_service.dart';

/// How a synced setting is kept on the phone.
enum CloudKind { boolean, text, integer, list }

/// A setting kept somewhere other than [StorageService] (the bank email's
/// password in the keychain): how to read and write it.
class CloudAdapter {
  const CloudAdapter({required this.read, required this.write, this.secret = false});

  final Future<Object?> Function() read;

  /// null removes it.
  final Future<void> Function(Object? value) write;

  /// Stored encrypted on nestiy.com.
  final bool secret;
}

/// Keeps My Wallet's settings with the account on nestiy.com (finance.php
/// settings, website v99), so every phone signed in has them and a new or
/// reset phone gets them back: the bank email alerts (with the found
/// transactions waiting for review and the inbox's app password), the
/// theme, tips and switches. Each setting's newest change wins.
class CloudSettingsService extends GetxService with WidgetsBindingObserver {
  /// The settings kept on nestiy.com, and how they're kept on the phone.
  static const synced = <String, CloudKind>{
    'bank_mail_enabled': CloudKind.boolean,
    'bank_mail_email': CloudKind.text,
    'bank_mail_host': CloudKind.text,
    'bank_mail_senders': CloudKind.list,
    'bank_mail_pending': CloudKind.text,
    'bank_mail_seen': CloudKind.list,
    'bank_mail_last_uid': CloudKind.integer,
    'bank_mail_uid_validity': CloudKind.integer,
    'bank_mail_checked_at': CloudKind.integer,
    'theme_mode': CloudKind.text,
    'nestiy_tips_dismissed': CloudKind.list,
    'nestiy_tour_seen': CloudKind.boolean,
    'budget_alerts_enabled': CloudKind.boolean,
    'budget_alerts_sent': CloudKind.list,
    'finance_show_closed_groups': CloudKind.boolean,
    'finance_amounts_hidden': CloudKind.boolean,
    'share_recent_people': CloudKind.list,
    'finance_carry_forward': CloudKind.text,
    'finance_carry_forward_auto': CloudKind.list,
  };

  /// When each setting last changed on this phone (ms), and which still
  /// have to be sent.
  static const _metaKey = 'cloud_settings_at';
  static const _dirtyKey = 'cloud_settings_dirty';

  /// Bumped after settings from nestiy.com were applied: services reload.
  final applied = 0.obs;

  final _adapters = <String, CloudAdapter>{};
  Map<String, int> _at = {};
  Set<String> _dirty = {};
  bool _applying = false;
  bool _signingOut = false;
  Timer? _pushTimer;

  StorageService get _storage => Get.find<StorageService>();
  bool get _signedIn => Get.isRegistered<AuthService>() && Get.find<AuthService>().user.value != null;

  CloudSettingsService init({bool listen = true}) {
    try {
      _at = (jsonDecode(_storage.getString(_metaKey) ?? '{}') as Map).map((k, v) => MapEntry(k as String, (v as num).toInt()));
    } catch (_) {
      _at = {};
    }
    _dirty = (_storage.getStringList(_dirtyKey) ?? const <String>[]).toSet();
    StorageService.onChanged = _changedLocally;
    if (Get.isRegistered<AuthService>()) {
      final auth = Get.find<AuthService>();
      // Runs before the other sign-out steps (registered first): clearing this
      // phone on sign-out must never clear the account's settings.
      auth.beforeSignOut(() async {
        _signingOut = true;
        _pushTimer?.cancel();
        await _flushNow();
      });
      ever(auth.user, (u) {
        if (u == null) {
          _at = {};
          _dirty = {};
          _storage.remove(_metaKey);
          _storage.remove(_dirtyKey);
        } else {
          _signingOut = false;
          unawaited(sync());
        }
      });
    }
    if (listen) WidgetsBinding.instance.addObserver(this);
    return this;
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    if (StorageService.onChanged == _changedLocally) StorageService.onChanged = null;
    _pushTimer?.cancel();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(sync());
    if (state == AppLifecycleState.paused) unawaited(_flushNow());
  }

  /// The services that read these settings read them again.
  void _reloadServices() {
    if (Get.isRegistered<ThemeService>()) Get.find<ThemeService>().reload();
    if (Get.isRegistered<TipsService>()) Get.find<TipsService>().reload();
    if (Get.isRegistered<BudgetAlertService>()) Get.find<BudgetAlertService>().reload();
    if (Get.isRegistered<BankMailService>()) unawaited(Get.find<BankMailService>().reload());
    if (Get.isRegistered<FinanceController>()) Get.find<FinanceController>().reloadSettings();
  }

  /// A setting kept outside [StorageService] (see [CloudAdapter]).
  void register(String key, CloudAdapter adapter) => _adapters[key] = adapter;

  bool _isSynced(String key) => synced.containsKey(key) || _adapters.containsKey(key);

  /// Called by [StorageService] (and adapters' owners) when a setting changes here.
  void changed(String key) => _changedLocally(key);

  void _changedLocally(String key) {
    if (_applying || _signingOut || !_isSynced(key) || !_signedIn) return;
    _at[key] = DateTime.now().millisecondsSinceEpoch;
    _dirty.add(key);
    _saveMeta();
    _pushTimer?.cancel();
    _pushTimer = Timer(const Duration(seconds: 2), () => unawaited(_flushNow()));
  }

  void _saveMeta() {
    _storage.setString(_metaKey, jsonEncode(_at));
    _storage.setStringList(_dirtyKey, _dirty.toList());
  }

  Future<Object?> _read(String key) async {
    final a = _adapters[key];
    if (a != null) return a.read();
    return switch (synced[key]!) {
      CloudKind.boolean => _storage.getBool(key),
      CloudKind.text => _storage.getString(key),
      CloudKind.integer => _storage.getInt(key),
      CloudKind.list => _storage.getStringList(key),
    };
  }

  Future<void> _write(String key, Object? value) async {
    final a = _adapters[key];
    if (a != null) return a.write(value);
    if (value == null) {
      await _storage.remove(key);
      return;
    }
    switch (synced[key]!) {
      case CloudKind.boolean:
        if (value is bool) await _storage.setBool(key, value);
      case CloudKind.text:
        await _storage.setString(key, value.toString());
      case CloudKind.integer:
        if (value is num) await _storage.setInt(key, value.toInt());
      case CloudKind.list:
        if (value is List) await _storage.setStringList(key, [for (final v in value) v.toString()]);
    }
  }

  Future<void> _flushNow() async {
    if (_dirty.isEmpty || !_signedIn || !Get.isRegistered<ApiClient>()) return;
    final keys = _dirty.toList();
    try {
      final body = <String, dynamic>{
        for (final k in keys)
          k: {
            'value': await _read(k),
            'at': _at[k] ?? DateTime.now().millisecondsSinceEpoch,
            if (_adapters[k]?.secret ?? false) 'secret': true,
          },
      };
      await Get.find<ApiClient>().post('finance', 'settings_save', {'settings': body});
      _dirty.removeAll(keys);
      _saveMeta();
    } catch (_) {
      // Offline or an older website: sent next time.
    }
  }

  /// Gets the account's settings and applies the newer ones here, then sends
  /// the ones changed on this phone (or never sent).
  Future<void> sync() async {
    if (!_signedIn || !Get.isRegistered<ApiClient>()) return;
    Map<String, dynamic> server;
    try {
      final r = await Get.find<ApiClient>().get('finance', 'settings');
      server = ((r['settings'] as Map?) ?? const {}).cast<String, dynamic>();
    } catch (_) {
      return; // offline, or a website before v99
    }
    var changedAny = false;
    _applying = true;
    try {
      for (final key in {...synced.keys, ..._adapters.keys}) {
        final s = server[key];
        final mine = _at[key];
        if (s is Map) {
          final at = (s['at'] as num?)?.toInt() ?? 0;
          if (mine == null || at > mine) {
            await _write(key, s['value']);
            _at[key] = at;
            _dirty.remove(key);
            changedAny = true;
          }
        } else if (mine == null && await _read(key) != null) {
          // Set on this phone before settings were kept with the account.
          _at[key] = DateTime.now().millisecondsSinceEpoch;
          _dirty.add(key);
        }
      }
    } finally {
      _applying = false;
    }
    _saveMeta();
    if (changedAny) {
      _reloadServices();
      applied.value++;
    }
    await _flushNow();
  }
}
