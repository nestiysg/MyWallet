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
