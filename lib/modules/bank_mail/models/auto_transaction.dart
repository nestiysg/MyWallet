/// A transaction found in a bank's alert email, waiting in the
/// Automatic Transactions folder until it's added to a group or dismissed.
class AutoTransaction {
  const AutoTransaction({
    required this.id,
    required this.amount,
    required this.isIncome,
    required this.date,
    required this.sender,
    required this.subject,
    this.currency,
    this.merchant,
    this.snippet = '',
  });

  // The email's Message-ID (or mailbox UID), so an email is read once.
  final String id;
  final double amount;
  final bool isIncome;
  final DateTime date;
  final String sender;
  final String subject;
  final String? currency;
  final String? merchant;
  // The start of the email, to check what it was.
  final String snippet;

  /// What to write as the transaction's info.
  String get note => merchant ?? subject;

  Map<String, dynamic> toJson() => {
    'id': id,
    'amount': amount,
    'isIncome': isIncome,
    'date': date.millisecondsSinceEpoch,
    'sender': sender,
    'subject': subject,
    'currency': currency,
    'merchant': merchant,
    'snippet': snippet,
  };

  factory AutoTransaction.fromJson(Map<String, dynamic> j) => AutoTransaction(
    id: j['id'] as String,
    amount: (j['amount'] as num).toDouble(),
    isIncome: j['isIncome'] as bool? ?? false,
    date: DateTime.fromMillisecondsSinceEpoch((j['date'] as num).toInt()),
    sender: j['sender'] as String? ?? '',
    subject: j['subject'] as String? ?? '',
    currency: j['currency'] as String?,
    merchant: j['merchant'] as String?,
    snippet: j['snippet'] as String? ?? '',
  );
}
