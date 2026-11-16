import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../api/shared_api.dart';
import '../../../shared/services/budget_alert_service.dart';
import '../../../shared/services/data_change_service.dart';
import '../../../shared/services/storage_service.dart';
import '../../auth/services/auth_service.dart';
import '../widgets/join_group_sheet.dart';

/// Shared groups around the app:
/// - when My Wallet opens or comes back to the front, a notification for each
///   transaction or payment the other members added since last time (there is
///   no push; nestiy.com also emails them);
/// - invitation links (mywallet://shared/join?code=...) open the join sheet.
class SharedGroupsService extends GetxService with WidgetsBindingObserver {
  static const _sinceKey = 'shared_activity_since';

  final _api = SharedApi();
  StreamSubscription<Uri>? _links;
  String? _pendingCode;
  bool _checking = false;

  AuthService get _auth => Get.find<AuthService>();
  StorageService get _storage => Get.find<StorageService>();

  Future<SharedGroupsService> init({bool listenForLinks = true}) async {
    WidgetsBinding.instance.addObserver(this);
    if (listenForLinks) {
      try {
        final links = AppLinks();
        _links = links.uriLinkStream.listen(_onLink);
      } catch (_) {
        // no link support here (tests)
      }
    }
    ever(_auth.user, (u) {
      if (u == null) {
        _storage.remove(_sinceKey);
      } else {
        _openPendingInvite();
        checkActivity();
      }
    });
    return this;
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _links?.cancel();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) checkActivity();
  }

  /// The code in an invitation link, if it is one.
  static String? inviteCode(Uri uri) {
    final isJoin = (uri.scheme == 'mywallet' && uri.host == 'shared' && uri.path == '/join') ||
        uri.path.endsWith('/wallet-join.html');
    if (!isJoin) return null;
    final code = (uri.queryParameters['code'] ?? '').toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    return code.length == 8 ? code : null;
  }

  void _onLink(Uri uri) {
    final code = inviteCode(uri);
    if (code == null) return;
    _pendingCode = code;
    _openPendingInvite();
  }

  /// Opens the join sheet for a link that arrived, once someone is signed in.
  void _openPendingInvite() {
    final code = _pendingCode;
    if (code == null || _auth.user.value == null) return;
    _pendingCode = null;
    // after the first frame, so the home screen is there under the sheet
    WidgetsBinding.instance.addPostFrameCallback((_) => JoinGroupSheet.show(code: code));
  }

  /// Notifies what the other members added since the last check. The first
  /// check on a phone only starts counting from now.
  Future<void> checkActivity() async {
    if (_checking || _auth.user.value == null) return;
    _checking = true;
    try {
      final saved = _storage.getInt(_sinceKey);
      if (saved == null) {
        _storage.setInt(_sinceKey, DateTime.now().millisecondsSinceEpoch);
        return;
      }
      final (items, now) = await _api.activity(DateTime.fromMillisecondsSinceEpoch(saved));
      _storage.setInt(_sinceKey, now.millisecondsSinceEpoch);
      if (items.isEmpty) return;
      final money = NumberFormat('#,##0.00');
      if (Get.isRegistered<BudgetAlertService>()) {
        final alerts = Get.find<BudgetAlertService>();
        for (final a in items.take(5)) {
          final amount = '${a.currency} ${money.format(a.amount.abs())}';
          await alerts.show(
            id: a.id.hashCode,
            title: a.groupName,
            body: a.isSettlement
                ? '${a.byName} recorded a payment of $amount.'
                : '${a.byName} added ${(a.note ?? '').trim().isEmpty ? 'a transaction' : '"${a.note!.trim()}"'} for $amount'
                      '${a.myShare != 0 ? ' · your share ${a.currency} ${money.format(a.myShare.abs())}' : ''}.',
            channelId: 'shared_groups',
            channelName: 'Shared groups',
          );
        }
        if (items.length > 5) {
          await alerts.show(
            id: 'shared-more'.hashCode,
            title: 'Shared groups',
            body: '${items.length - 5} more new transactions in your shared groups.',
            channelId: 'shared_groups',
            channelName: 'Shared groups',
          );
        }
      }
      // the lists show what they added
      if (Get.isRegistered<DataChangeService>()) Get.find<DataChangeService>().notifyDataChanged();
    } catch (_) {
      // try again next time the app opens
    } finally {
      _checking = false;
    }
  }
}
