import '../../finance/models/finance_group_model.dart';

/// How a shared transaction is split between people.
enum SplitMode {
  equal('Equally'),
  percent('By %'),
  exact('Exact amounts');

  const SplitMode(this.label);
  final String label;

  static SplitMode fromName(String? name) => values.firstWhere((m) => m.name == name, orElse: () => SplitMode.equal);
}

/// Someone's totals in a shared group: what they paid (or received), their
/// portions, and their balance (positive: the others owe them).
class SharedPerson {
  const SharedPerson({
    required this.id,
    required this.name,
    this.isOwner = false,
    this.isMember = true,
    this.paid = 0,
    this.share = 0,
    this.net = 0,
  });

  final int id;
  final String name;
  final bool isOwner;

  /// False for someone who left (their history stays).
  final bool isMember;
  final double paid;
  final double share;
  final double net;

  factory SharedPerson.fromJson(Map<String, dynamic> j) => SharedPerson(
    id: (j['id'] as num?)?.toInt() ?? 0,
    name: (j['name'] as String?) ?? '',
    isOwner: j['isOwner'] == true,
    isMember: j['isMember'] != false,
    paid: (j['paid'] as num?)?.toDouble() ?? 0,
    share: (j['share'] as num?)?.toDouble() ?? 0,
    net: (j['net'] as num?)?.toDouble() ?? 0,
  );
}

/// One payment that settles up: [from] pays [to].
class SettleUp {
  const SettleUp({required this.from, required this.to, required this.amount});

  final int from;
  final int to;
  final double amount;

  factory SettleUp.fromJson(Map<String, dynamic> j) => SettleUp(
    from: (j['from'] as num?)?.toInt() ?? 0,
    to: (j['to'] as num?)?.toInt() ?? 0,
    amount: (j['amount'] as num?)?.toDouble() ?? 0,
  );
}

/// A shared group with everyone's totals and the payments that settle it up.
class SharedGroupDetails {
  const SharedGroupDetails({required this.group, required this.people, required this.settleUp});

  final FinanceGroupModel group;
  final List<SharedPerson> people;
  final List<SettleUp> settleUp;

  SharedPerson? person(int id) {
    for (final p in people) {
      if (p.id == id) return p;
    }
    return null;
  }

  String nameOf(int id) => person(id)?.name ?? group.member(id)?.name ?? 'Someone';

  factory SharedGroupDetails.fromJson(Map<String, dynamic> j) => SharedGroupDetails(
    group: FinanceGroupModel.fromJson((j['group'] as Map).cast<String, dynamic>()),
    people: [
      for (final p in (j['people'] as List? ?? const []))
        if (p is Map) SharedPerson.fromJson(p.cast<String, dynamic>()),
    ],
    settleUp: [
      for (final s in (j['settleUp'] as List? ?? const []))
        if (s is Map) SettleUp.fromJson(s.cast<String, dynamic>()),
    ],
  );
}

/// An invitation to a shared group: a code anyone can use for 7 days.
class SharedInvite {
  const SharedInvite({required this.code, required this.url, required this.message, required this.expiresAt});

  final String code;
  final String url;
  final String message;
  final DateTime expiresAt;

  String get prettyCode => code.length == 8 ? '${code.substring(0, 4)}-${code.substring(4)}' : code;

  factory SharedInvite.fromJson(Map<String, dynamic> j) => SharedInvite(
    code: (j['code'] as String?) ?? '',
    url: (j['url'] as String?) ?? '',
    message: (j['message'] as String?) ?? '',
    expiresAt: DateTime.fromMillisecondsSinceEpoch((j['expiresAt'] as num?)?.toInt() ?? 0),
  );
}

/// What an invitation code is for, before joining.
class SharedInviteInfo {
  const SharedInviteInfo({required this.groupName, required this.ownerName, required this.memberCount, required this.currency});

  final String groupName;
  final String ownerName;
  final int memberCount;
  final String currency;

  factory SharedInviteInfo.fromJson(Map<String, dynamic> j) => SharedInviteInfo(
    groupName: (j['groupName'] as String?) ?? '',
    ownerName: (j['ownerName'] as String?) ?? '',
    memberCount: (j['memberCount'] as num?)?.toInt() ?? 0,
    currency: (j['currency'] as String?) ?? '',
  );
}

/// Something another member added to a shared group (for notifications).
class SharedActivity {
  const SharedActivity({
    required this.id,
    required this.groupId,
    required this.groupName,
    required this.byName,
    required this.amount,
    required this.currency,
    this.note,
    this.isSettlement = false,
    this.myShare = 0,
    required this.createdAt,
  });

  final String id;
  final String groupId;
  final String groupName;
  final String byName;
  final double amount;
  final String currency;
  final String? note;
  final bool isSettlement;
  final double myShare;
  final DateTime createdAt;

  factory SharedActivity.fromJson(Map<String, dynamic> j) => SharedActivity(
    id: (j['id'] as String?) ?? '',
    groupId: (j['groupId'] as String?) ?? '',
    groupName: (j['groupName'] as String?) ?? '',
    byName: (j['byName'] as String?) ?? '',
    amount: (j['amount'] as num?)?.toDouble() ?? 0,
    currency: (j['currency'] as String?) ?? '',
    note: j['note'] as String?,
    isSettlement: j['isSettlement'] == true,
    myShare: (j['myShare'] as num?)?.toDouble() ?? 0,
    createdAt: DateTime.fromMillisecondsSinceEpoch((j['createdAt'] as num?)?.toInt() ?? 0),
  );
}
