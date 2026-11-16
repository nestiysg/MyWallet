
import '../../../app/config.dart';

import '../../finance/models/finance_group_model.dart';

class FinanceItemModel {
  final String id; // ID on nestiy.com
  final String itemCode; // e.g. "FTX-XJWK-4821"
  final FinanceGroupType type;
  final String groupId;
  final String groupCode;
  final String groupName;
  final String currency;
  final double amount;
  final String? note;
  final String noteLowercase;
  final DateTime date;
  final bool isRecurring;
  final BudgetResetFrequency? recurringFrequency;
  final String? recurringRuleId;
  final String? billUrl;
  final String? photoId;
  final bool isActive;

  // Shared groups (website v92): who paid (or received) it, who added it,
  // how it's split and each person's portion; this user's portion.
  final int? paidBy;
  final int? addedBy;
  final String? splitMode;
  final List<ItemSplit> splits;
  final double? myShare;

  /// A payment between two members (settling up), not spending.
  final bool isSettlement;
  final DateTime createdAt;
  final DateTime updatedAt;

  const FinanceItemModel({
    required this.id,
    required this.itemCode,
    required this.type,
    required this.groupId,
    required this.groupCode,
    required this.groupName,
    required this.currency,
    required this.amount,
    this.note,
    this.noteLowercase = '',
    required this.date,
    this.isRecurring = false,
    this.recurringFrequency,
    this.recurringRuleId,
    this.billUrl,
    this.photoId,
    this.isActive = true,
    this.paidBy,
    this.addedBy,
    this.splitMode,
    this.splits = const [],
    this.myShare,
    this.isSettlement = false,
    required this.createdAt,
    required this.updatedAt,
  });

  /// From the nestiy.com API (finance.php). [billUrl] is a full address;
  /// load it with the sign-in token (ApiClient.photoHeaders).
  factory FinanceItemModel.fromJson(Map<String, dynamic> j) => FinanceItemModel(
    id: j['id'] as String,
    itemCode: (j['itemCode'] as String?) ?? '',
    type: FinanceGroupType.fromName(j['type'] as String?),
    groupId: (j['groupId'] as String?) ?? '',
    groupCode: (j['groupCode'] as String?) ?? '',
    groupName: (j['groupName'] as String?) ?? '',
    currency: (j['currency'] as String?) ?? 'USD',
    amount: (j['amount'] as num?)?.toDouble() ?? 0,
    note: j['note'] as String?,
    noteLowercase: ((j['note'] as String?) ?? '').toLowerCase(),
    date: DateTime.fromMillisecondsSinceEpoch((j['date'] as num?)?.toInt() ?? 0),
    isRecurring: j['isRecurring'] == true,
    recurringFrequency: j['recurringFrequency'] == null ? null : BudgetResetFrequency.fromName(j['recurringFrequency'] as String?),
    recurringRuleId: j['recurringRuleId'] as String?,
    billUrl: j['billUrl'] == null ? null : AppConfig.absolute(j['billUrl'] as String),
    photoId: j['photoId'] as String?,
    paidBy: (j['paidBy'] as num?)?.toInt(),
    addedBy: (j['addedBy'] as num?)?.toInt(),
    splitMode: j['splitMode'] as String?,
    splits: [
      for (final x in (j['splits'] as List? ?? const []))
        if (x is Map) ItemSplit.fromJson(x.cast<String, dynamic>()),
    ],
    myShare: (j['myShare'] as num?)?.toDouble(),
    isSettlement: j['isSettlement'] == true,
    createdAt: DateTime.fromMillisecondsSinceEpoch((j['createdAt'] as num?)?.toInt() ?? 0),
    updatedAt: DateTime.fromMillisecondsSinceEpoch((j['updatedAt'] as num?)?.toInt() ?? 0),
  );
}

/// One person's portion of a shared transaction. [value] is what was
/// entered: a percentage or an exact amount (none for an equal split).
class ItemSplit {
  const ItemSplit({required this.userId, required this.amount, this.value});

  final int userId;
  final double amount;
  final double? value;

  factory ItemSplit.fromJson(Map<String, dynamic> j) => ItemSplit(
    userId: (j['userId'] as num?)?.toInt() ?? 0,
    amount: (j['amount'] as num?)?.toDouble() ?? 0,
    value: (j['value'] as num?)?.toDouble(),
  );
}
