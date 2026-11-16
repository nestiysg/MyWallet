import 'package:get/get.dart';

import '../modules/finance/models/finance_group_model.dart';
import '../modules/shared_groups/models/shared_models.dart';
import 'api_client.dart';

/// Shared groups on nestiy.com (finance.php shared_*, website v92).
class SharedApi {
  ApiClient get _api => Get.find<ApiClient>();

  static SharedGroupDetails _details(Map<String, dynamic> r) => SharedGroupDetails.fromJson(r);

  /// The group, everyone's totals and the payments that settle it up.
  Future<SharedGroupDetails> group(String groupId) async =>
      _details(await _api.get('finance', 'shared_group', query: {'groupId': groupId}));

  Future<SharedInvite> invite(String groupId) async =>
      SharedInvite.fromJson(await _api.post('finance', 'shared_invite', {'groupId': groupId}));

  Future<SharedInviteInfo> inviteInfo(String code) async =>
      SharedInviteInfo.fromJson(await _api.get('finance', 'shared_invite_info', query: {'code': code}));

  Future<FinanceGroupModel> join(String code) async {
    final r = await _api.post('finance', 'shared_join', {'code': code});
    return FinanceGroupModel.fromJson((r['group'] as Map).cast<String, dynamic>());
  }

  Future<void> leave(String groupId) => _api.post('finance', 'shared_leave', {'groupId': groupId});

  Future<SharedGroupDetails> remove(String groupId, int userId) async =>
      _details(await _api.post('finance', 'shared_remove', {'groupId': groupId, 'userId': userId}));

  /// Records [fromUserId] paying [toUserId] back.
  Future<SharedGroupDetails> settle(String groupId, {required int fromUserId, required int toUserId, required double amount}) async =>
      _details(await _api.post('finance', 'shared_settle', {
        'groupId': groupId,
        'fromUserId': fromUserId,
        'toUserId': toUserId,
        'amount': amount,
        'date': DateTime.now().millisecondsSinceEpoch,
      }));

  Future<FinanceGroupModel> setEmailNotify(String groupId, bool email) async {
    final r = await _api.post('finance', 'shared_notify', {'groupId': groupId, 'email': email});
    return FinanceGroupModel.fromJson((r['group'] as Map).cast<String, dynamic>());
  }

  /// What the other members added since [since], and the server's time to ask from next.
  Future<(List<SharedActivity>, DateTime)> activity(DateTime since) async {
    final r = await _api.get('finance', 'shared_activity', query: {'since': '${since.millisecondsSinceEpoch}'});
    return (
      [
        for (final i in (r['items'] as List? ?? const []))
          if (i is Map) SharedActivity.fromJson(i.cast<String, dynamic>()),
      ],
      DateTime.fromMillisecondsSinceEpoch((r['now'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch),
    );
  }
}
