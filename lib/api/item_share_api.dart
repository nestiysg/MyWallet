import 'package:get/get.dart';

import '../modules/expense_share/models/item_share.dart';
import '../modules/shared_groups/models/shared_models.dart';
import 'api_client.dart';

/// One transaction shared with people by link (finance.php item_share*, website v99).
class ItemShareApi {
  ApiClient get _api => Get.find<ApiClient>();

  /// Makes or updates the link. [people]: {name, value?, isMe?}.
  Future<ItemShare> share(String itemId, SplitMode mode, List<Map<String, dynamic>> people) async =>
      ItemShare.fromResponse(await _api.post('finance', 'item_share', {
        'itemId': itemId,
        'mode': mode.name,
        'people': people,
      }))!;

  /// The transaction's link, or null when it isn't shared.
  Future<ItemShare?> get(String itemId) async =>
      ItemShare.fromResponse(await _api.get('finance', 'item_share_get', query: {'itemId': itemId}));

  Future<void> stop(String itemId) => _api.post('finance', 'item_share_delete', {'itemId': itemId});
}

/// One amount someone owes: from a shared group's settle-up or a transaction shared by link.
class OwedEntry {
  const OwedEntry({
    required this.name,
    required this.amount,
    required this.currency,
    required this.fromGroup,
    this.groupId,
    this.groupName,
    this.itemId,
    this.note,
    this.date,
  });

  final String name;
  final double amount;
  final String currency;

  /// A shared group's balance (settled in the group); else a transaction shared by link.
  final bool fromGroup;
  final String? groupId;
  final String? groupName;
  final String? itemId;
  final String? note;
  final DateTime? date;

  factory OwedEntry.fromJson(Map<String, dynamic> j) => OwedEntry(
    name: (j['name'] as String?) ?? '',
    amount: (j['amount'] as num?)?.toDouble() ?? 0,
    currency: (j['currency'] as String?) ?? '',
    fromGroup: j['source'] == 'group',
    groupId: j['groupId'] as String?,
    groupName: j['groupName'] as String?,
    itemId: j['itemId'] as String?,
    note: j['note'] as String?,
    date: j['date'] == null ? null : DateTime.fromMillisecondsSinceEpoch((j['date'] as num).toInt()),
  );
}

/// What this user owes others and what others owe them (finance.php owed, website v102).
class OwedApi {
  ApiClient get _api => Get.find<ApiClient>();

  Future<(List<OwedEntry>, List<OwedEntry>)> load() async {
    final r = await _api.get('finance', 'owed');
    List<OwedEntry> list(Object? v) => [
      for (final e in (v as List? ?? const []))
        if (e is Map) OwedEntry.fromJson(e.cast<String, dynamic>()),
    ];
    return (list(r['owe']), list(r['owed']));
  }

  /// Marks a person of a link share as paid (or not).
  Future<void> setPaid(String itemId, String name, bool paid) =>
      _api.post('finance', 'item_share_paid', {'itemId': itemId, 'name': name, 'paid': paid});
}
