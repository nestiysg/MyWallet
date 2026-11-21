import '../../shared_groups/models/shared_models.dart';

/// One person in a shared transaction: their portion, and what was entered
/// for them (a percentage or an exact amount).
class SharePerson {
  const SharePerson({required this.name, this.isMe = false, this.value, this.amount = 0});

  final String name;
  final bool isMe;
  final double? value;
  final double amount;

  factory SharePerson.fromJson(Map<String, dynamic> j) => SharePerson(
    name: (j['name'] as String?) ?? '',
    isMe: j['isMe'] == true,
    value: (j['value'] as num?)?.toDouble(),
    amount: (j['amount'] as num?)?.toDouble() ?? 0,
  );
}

/// A transaction shared by link (website v99): anyone with the link sees it,
/// each person's share and the receipt, without an account.
class ItemShare {
  const ItemShare({
    required this.code,
    required this.url,
    required this.mode,
    required this.people,
    required this.message,
    this.hasReceipt = false,
  });

  final String code;
  final String url;
  final SplitMode mode;
  final List<SharePerson> people;

  /// The text sent with the link: what it was, each person's share, the link.
  final String message;
  final bool hasReceipt;

  static ItemShare? fromResponse(Map<String, dynamic> r) {
    final s = r['share'];
    if (s is! Map) return null;
    final j = s.cast<String, dynamic>();
    return ItemShare(
      code: (j['code'] as String?) ?? '',
      url: (j['url'] as String?) ?? '',
      mode: SplitMode.fromName(j['mode'] as String?),
      people: [
        for (final p in (j['people'] as List? ?? const []))
          if (p is Map) SharePerson.fromJson(p.cast<String, dynamic>()),
      ],
      message: (r['message'] as String?) ?? '',
      hasReceipt: j['hasReceipt'] == true,
    );
  }
}
