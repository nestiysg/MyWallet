import 'dart:convert';

import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../shared/services/budget_alert_service.dart';
import '../../auth/services/auth_service.dart';
import '../../../shared/services/cloud_settings_service.dart';
import '../../../shared/services/storage_service.dart';
import '../models/auto_transaction.dart';
import '../models/bank_alert_parser.dart';

/// Reads the user's bank alert emails and parks each transaction in the
/// Automatic Transactions folder (Home) for them to review.
///
/// It logs in to the user's own inbox (IMAP) from this phone, whenever
/// the app opens or comes back to the front, and reads only emails from
/// the bank addresses the user listed. The email password stays in this
/// phone's keychain; nothing is sent to nestiy.com until the user adds a
/// transaction to a group. Found transactions stay on this phone too.
class BankMailService extends GetxService with WidgetsBindingObserver {
  static const _enabledKey = 'bank_mail_enabled';
  static const _emailKey = 'bank_mail_email';
  static const _hostKey = 'bank_mail_host';
  static const _sendersKey = 'bank_mail_senders';
  static const _pendingKey = 'bank_mail_pending';
  static const _seenKey = 'bank_mail_seen';
  static const _lastUidKey = 'bank_mail_last_uid';
  static const _validityKey = 'bank_mail_uid_validity';
  static const _checkedKey = 'bank_mail_checked_at';
  static const _passwordKey = 'bank_mail_password';

  /// How far back the first check looks.
  static const firstLookBack = Duration(days: 7);

  final _secure = const FlutterSecureStorage();

  final enabled = false.obs;
  final email = ''.obs;
  final host = ''.obs;
  final senders = <String>[].obs;
  final pending = <AutoTransaction>[].obs;
  final isChecking = false.obs;
  final lastError = RxnString();
  final lastChecked = Rxn<DateTime>();
  final hasPassword = false.obs;

  StorageService get _storage => Get.find<StorageService>();

  CloudSettingsService? get _cloud => Get.isRegistered<CloudSettingsService>() ? Get.find<CloudSettingsService>() : null;

  Future<BankMailService> init() async {
    // The inbox's app password is kept with the account too (encrypted on
    // nestiy.com), so another phone signed in to it can check the inbox.
    _cloud?.register(
      _passwordKey,
      CloudAdapter(
        secret: true,
        read: () async => await _secure.read(key: _passwordKey),
        write: (v) async {
          if (v is String && v.isNotEmpty) {
            await _secure.write(key: _passwordKey, value: v);
          } else {
            await _secure.delete(key: _passwordKey);
          }
        },
      ),
    );
    await _load();
    WidgetsBinding.instance.addObserver(this);
    // Signing out forgets the inbox and the folder, so the next person
    // on this phone starts clean (the account keeps them on nestiy.com).
    Get.find<AuthService>().beforeSignOut(clearAll);
    return this;
  }

  /// Settings from another phone arrived (CloudSettingsService): read them again.
  Future<void> reload() async {
    await _load();
    if (enabled.value) check();
  }

  Future<void> _load() async {
    enabled.value = _storage.getBool(_enabledKey) ?? false;
    email.value = _storage.getString(_emailKey) ?? '';
    host.value = _storage.getString(_hostKey) ?? '';
    senders.assignAll(_storage.getStringList(_sendersKey) ?? const []);
    final checked = _storage.getInt(_checkedKey);
    if (checked != null) lastChecked.value = DateTime.fromMillisecondsSinceEpoch(checked);
    try {
      final raw = _storage.getString(_pendingKey);
      if (raw != null) {
        pending.assignAll([
          for (final j in jsonDecode(raw) as List) AutoTransaction.fromJson((j as Map).cast<String, dynamic>()),
        ]);
      }
      hasPassword.value = (await _secure.read(key: _passwordKey) ?? '').isNotEmpty;
    } catch (_) {
      // A damaged list starts empty.
    }
  }

  /// Forgets everything: settings, password, found transactions.
  Future<void> clearAll() async {
    await disconnect();
    pending.clear();
    senders.clear();
    email.value = '';
    host.value = '';
    lastChecked.value = null;
    for (final k in [_emailKey, _hostKey, _sendersKey, _pendingKey, _seenKey, _checkedKey]) {
      await _storage.remove(k);
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) check();
  }

  bool get isSetUp =>
      email.value.isNotEmpty && host.value.isNotEmpty && senders.isNotEmpty && hasPassword.value;

  /// The usual IMAP server for an email address's provider.
  static String suggestHost(String address) {
    final domain = address.split('@').last.toLowerCase().trim();
    if (domain.isEmpty || !address.contains('@')) return '';
    if (domain == 'gmail.com' || domain == 'googlemail.com') return 'imap.gmail.com';
    if (domain.startsWith('yahoo.') || domain == 'ymail.com') return 'imap.mail.yahoo.com';
    if (domain == 'icloud.com' || domain == 'me.com' || domain == 'mac.com') return 'imap.mail.me.com';
    if (domain.startsWith('outlook.') || domain.startsWith('hotmail.') || domain.startsWith('live.') || domain == 'msn.com') {
      return 'outlook.office365.com';
    }
    return 'imap.$domain';
  }

  /// Saves the settings. An empty [password] keeps the saved one.
  Future<void> save({
    required bool on,
    required String emailAddress,
    required String imapHost,
    required List<String> bankSenders,
    String password = '',
  }) async {
    final changedAccount =
        emailAddress.trim().toLowerCase() != email.value || imapHost.trim() != host.value;
    enabled.value = on;
    email.value = emailAddress.trim().toLowerCase();
    host.value = imapHost.trim();
    senders.assignAll(bankSenders.map((s) => s.trim().toLowerCase()).where((s) => s.isNotEmpty).toSet());
    await _storage.setBool(_enabledKey, on);
    await _storage.setString(_emailKey, email.value);
    await _storage.setString(_hostKey, host.value);
    await _storage.setStringList(_sendersKey, senders.toList());
    if (password.isNotEmpty) {
      await _secure.write(key: _passwordKey, value: password);
      hasPassword.value = true;
      _cloud?.changed(_passwordKey);
    }
    // Another mailbox: start again from the last week.
    if (changedAccount) {
      await _storage.remove(_lastUidKey);
      await _storage.remove(_validityKey);
    }
  }

  /// Forgets the email password and turns the feature off.
  Future<void> disconnect() async {
    await _secure.delete(key: _passwordKey);
    hasPassword.value = false;
    _cloud?.changed(_passwordKey);
    enabled.value = false;
    await _storage.setBool(_enabledKey, false);
    await _storage.remove(_lastUidKey);
    await _storage.remove(_validityKey);
  }

  /// Looks for new bank emails. Returns how many transactions were found,
  /// or null when it couldn't check (see [lastError]). [force] checks even
  /// when the feature is off (the settings page's test button).
  Future<int?> check({bool force = false}) async {
    if ((!enabled.value && !force) || !isSetUp || isChecking.value) return null;
    final password = await _secure.read(key: _passwordKey);
    if (password == null || password.isEmpty) return null;
    isChecking.value = true;
    lastError.value = null;
    try {
      final seen = (_storage.getStringList(_seenKey) ?? const <String>[]).toSet();
      final result = await fetchNew(
        host: host.value,
        user: email.value,
        password: password,
        senders: senders.toList(),
        lastUid: _storage.getInt(_lastUidKey) ?? 0,
        uidValidity: _storage.getInt(_validityKey),
        seen: seen,
        since: DateTime.now().subtract(firstLookBack),
      );
      final found = result.found;

      if (result.lastUid > 0) await _storage.setInt(_lastUidKey, result.lastUid);
      if (result.uidValidity != null) await _storage.setInt(_validityKey, result.uidValidity!);
      // The newest 1000 email ids are enough to never read one twice.
      final seenList = seen.toList();
      await _storage.setStringList(
        _seenKey,
        seenList.length > 1000 ? seenList.sublist(seenList.length - 1000) : seenList,
      );
      if (found.isNotEmpty) {
        pending.insertAll(0, found..sort((a, b) => b.date.compareTo(a.date)));
        await _savePending();
        await _notify(found);
      }
      lastChecked.value = DateTime.now();
      await _storage.setInt(_checkedKey, lastChecked.value!.millisecondsSinceEpoch);
      return found.length;
    } on ImapException catch (e) {
      lastError.value = _explain(e.message ?? e.toString());
      return null;
    } catch (e) {
      lastError.value = _explain(e.toString());
      return null;
    } finally {
      isChecking.value = false;
    }
  }

  /// Logs in to the mailbox and reads the bank emails newer than
  /// [lastUid] (or since [since] when starting, or when the mailbox's
  /// [uidValidity] changed). Emails whose id is in [seen] are skipped;
  /// new ids are added to it. Doesn't mark anything as read.
  static Future<BankMailFetch> fetchNew({
    required String host,
    int port = 993,
    bool isSecure = true,
    required String user,
    required String password,
    required List<String> senders,
    required int lastUid,
    required int? uidValidity,
    required Set<String> seen,
    required DateTime since,
  }) async {
    final client = ImapClient(isLogEnabled: false);
    try {
      await client.connectToServer(host, port, isSecure: isSecure, timeout: const Duration(seconds: 20));
      await client.login(user, password);
      final box = await client.selectInbox();

      final validity = box.uidValidity;
      if (validity != null && validity != uidValidity) lastUid = 0;

      // Emails newer than the last one read, or from the last week the
      // first time. Senders are matched here rather than by the server,
      // as servers differ on whether "dbs.com" matches an address at it.
      final sinceText = DateFormat('d-MMM-yyyy', 'en_US').format(since);
      final criteria = lastUid > 0 ? 'UID ${lastUid + 1}:*' : 'SINCE $sinceText';
      final search = await client.uidSearchMessages(searchCriteria: criteria);
      final all = (search.matchingSequence?.toList() ?? const <int>[]).where((u) => u > lastUid).toList()
        ..sort();

      // Who sent each one (just the envelope), then only the bank emails.
      final uids = <int>[];
      for (var i = 0; i < all.length; i += 100) {
        final batch = all.sublist(i, i + 100 > all.length ? all.length : i + 100);
        final heads = await client.uidFetchMessages(MessageSequence.fromIds(batch, isUid: true), '(UID ENVELOPE)');
        for (final m in heads.messages) {
          final from = m.from?.firstOrNull?.email.toLowerCase() ?? '';
          if (m.uid != null && isFromBank(from, senders)) uids.add(m.uid!);
        }
      }
      uids.sort();

      final found = <AutoTransaction>[];
      for (var i = 0; i < uids.length; i += 20) {
        final batch = uids.sublist(i, i + 20 > uids.length ? uids.length : i + 20);
        final fetched = await client.uidFetchMessages(MessageSequence.fromIds(batch, isUid: true), 'BODY.PEEK[]');
        for (final message in fetched.messages) {
          final id = message.getHeaderValue('message-id')?.trim() ?? 'uid:$validity:${message.uid}';
          if (seen.contains(id)) continue;
          seen.add(id);
          final subject = message.decodeSubject() ?? '';
          final body = message.decodeTextPlainPart() ?? message.decodeTextHtmlPart() ?? '';
          final parsed = BankAlertParser.parse(subject: subject, body: body);
          if (parsed == null) continue;
          final text = BankAlertParser.plainText(body);
          found.add(
            AutoTransaction(
              id: id,
              amount: parsed.amount,
              isIncome: parsed.isIncome,
              currency: parsed.currency,
              merchant: parsed.merchant,
              date: message.decodeDate()?.toLocal() ?? DateTime.now(),
              sender: message.from?.firstOrNull?.email ?? '',
              subject: subject,
              snippet: text.length > 280 ? '${text.substring(0, 280)}…' : text,
            ),
          );
        }
      }
      return BankMailFetch(
        found: found,
        lastUid: all.isEmpty ? lastUid : all.last,
        uidValidity: validity,
      );
    } finally {
      try {
        await client.logout();
      } catch (_) {}
      try {
        await client.disconnect();
      } catch (_) {}
    }
  }

  /// Takes a transaction out of the folder (added to a group, or dismissed).
  Future<void> remove(AutoTransaction t) async {
    pending.removeWhere((p) => p.id == t.id);
    await _savePending();
  }

  Future<void> _savePending() =>
      _storage.setString(_pendingKey, jsonEncode([for (final p in pending) p.toJson()]));

  /// Whether [from] is one of the bank [senders]: the same address, or
  /// an address at a listed domain ("dbs.com" matches alerts@dbs.com and
  /// ibanking.alert@notify.dbs.com).
  static bool isFromBank(String from, List<String> senders) {
    final address = from.toLowerCase().trim();
    final domain = address.split('@').last;
    for (final raw in senders) {
      final s = raw.toLowerCase().trim();
      if (s.isEmpty) continue;
      if (s.contains('@') ? address == s : (domain == s || domain.endsWith('.$s'))) return true;
    }
    return false;
  }

  static String _explain(String error) {
    final e = error.toLowerCase();
    if (e.contains('authenticat') || e.contains('login') || e.contains('credentials') || e.contains('password')) {
      return 'Couldn’t sign in to your email. Check the address and the app password.';
    }
    if (e.contains('host') || e.contains('socket') || e.contains('connection') || e.contains('timed out')) {
      return 'Couldn’t reach the email server. Check the server name and your connection.';
    }
    return 'Couldn’t check your email: $error';
  }

  Future<void> _notify(List<AutoTransaction> found) async {
    final money = NumberFormat('#,##0.00');
    final first = found.first;
    final what = '${first.currency ?? ''} ${money.format(first.amount)}'.trim();
    await Get.find<BudgetAlertService>().show(
      id: 'bank_mail'.hashCode & 0x7fffffff,
      title: found.length == 1 ? 'New bank transaction' : '${found.length} new bank transactions',
      body: found.length == 1
          ? '${first.isIncome ? 'Received' : 'Spent'} $what${first.merchant != null ? ' · ${first.merchant}' : ''}. '
                'Review it in My Wallet.'
          : 'Review them in Automatic Transactions in My Wallet.',
      channelId: 'bank_transactions',
      channelName: 'Bank transactions',
    );
  }
}

/// What [BankMailService.fetchNew] found, and where to carry on next time.
class BankMailFetch {
  const BankMailFetch({required this.found, required this.lastUid, this.uidValidity});

  final List<AutoTransaction> found;
  final int lastUid;
  final int? uidValidity;
}
