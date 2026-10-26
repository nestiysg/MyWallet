/// A transaction read from a bank's alert email.
class ParsedBankAlert {
  const ParsedBankAlert({
    required this.amount,
    required this.isIncome,
    this.currency,
    this.merchant,
  });

  final double amount;
  final bool isIncome;
  // e.g. SGD; null when the email only shows "$".
  final String? currency;
  // Where the money went or came from, when the email says.
  final String? merchant;
}

/// Reads bank transaction alerts ("You've spent SGD 25.80 at COLD STORAGE",
/// "SGD 3,000.00 has been credited to your account from ACME PTE LTD").
/// Banks word these differently, so this looks for an amount with a
/// currency, words that say money went out or came in, and the place
/// after "at", "to" or "from". Emails without an amount, and one-time
/// password emails, are not transactions.
class BankAlertParser {
  static const _currencies = {
    'SGD': 'SGD', r'S$': 'SGD', 'USD': 'USD', r'US$': 'USD', 'MYR': 'MYR', 'RM': 'MYR',
    'EUR': 'EUR', '€': 'EUR', 'GBP': 'GBP', '£': 'GBP', 'INR': 'INR', '₹': 'INR',
    'LKR': 'LKR', 'AUD': 'AUD', r'A$': 'AUD', 'HKD': 'HKD', 'JPY': 'JPY', '¥': 'JPY',
    'IDR': 'IDR', 'THB': 'THB', 'PHP': 'PHP', 'CNY': 'CNY', 'NZD': 'NZD', 'CAD': 'CAD',
  };

  static final _number = r'(\d{1,3}(?:,\d{3})+(?:\.\d{1,2})?|\d+(?:\.\d{1,2})?)';
  static final _currencyPattern = [
    ..._currencies.keys.map(RegExp.escape),
    r'\$',
  ].join('|');
  static final _amountBefore = RegExp('($_currencyPattern)\\s?$_number', caseSensitive: false);
  static final _amountAfter = RegExp('$_number\\s?(SGD|USD|MYR|EUR|GBP|INR|LKR|AUD|HKD|JPY|IDR|THB|PHP|CNY|NZD|CAD)\\b', caseSensitive: false);

  static final _notTransaction = RegExp(
    r'\b(otp|one[- ]time password|verification code|e-?statement|statement is ready|log ?in alert|password)\b',
    caseSensitive: false,
  );
  static final _incomeWords = RegExp(
    r"\b(credited|received|incoming|deposit(ed)?|refund(ed)?|salary|cashback|inward|credit to your|has been paid to you|you'?ve got money|funds? (have|has) arrived)\b",
    caseSensitive: false,
  );
  static final _expenseWords = RegExp(
    r"\b(debited|spent|purchase[sd]?|payment|paid|withdraw(n|al)|charged|transaction|card ending|transfer(red)? to|sent|outgoing|bill)\b",
    caseSensitive: false,
  );
  static final _merchant = RegExp(
    r"\b(?:at|to|from|merchant|payee|beneficiary|recipient)\s*[:\-]?\s+([A-Z0-9][A-Za-z0-9&'.\-*/ ]{1,40}?)(?=\s+(?:on|for|via|using|with|at|ref|reference|if|from|to|was|is|has|have|were|and)\b|[.,;\n]|\s{2,}|$)",
  );
  // Words after "at"/"to" that aren't a place.
  static final _notMerchant = RegExp(
    r'^((your|you|the|a|an|my|our|this|account|card|sgd|usd)\b|\d)',
    caseSensitive: false,
  );

  /// Null when the email isn't a transaction alert.
  static ParsedBankAlert? parse({required String subject, required String body}) {
    final text = '$subject\n${plainText(body)}';
    if (_notTransaction.hasMatch(subject)) return null;

    double? amount;
    String? currency;
    final before = _amountBefore.firstMatch(text);
    final after = _amountAfter.firstMatch(text);
    final m = before != null && (after == null || before.start <= after.start) ? before : after;
    if (m == null) return null;
    if (m == before) {
      final symbol = m.group(1)!;
      currency = _currencies[symbol.toUpperCase()] ?? _currencies[symbol];
      amount = double.tryParse(m.group(2)!.replaceAll(',', ''));
    } else {
      currency = m.group(2)!.toUpperCase();
      amount = double.tryParse(m.group(1)!.replaceAll(',', ''));
    }
    if (amount == null || amount <= 0) return null;

    // Income only when it says so and nothing says money went out, or
    // the income words outnumber the spending ones.
    final income = _incomeWords.allMatches(text).length;
    final expense = _expenseWords.allMatches(text).length;
    final isIncome = income > 0 && income >= expense;

    String? merchant;
    for (final mm in _merchant.allMatches(text)) {
      final name = mm.group(1)!.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (name.length < 2 || _notMerchant.hasMatch(name)) continue;
      merchant = name;
      break;
    }

    return ParsedBankAlert(amount: amount, isIncome: isIncome, currency: currency, merchant: merchant);
  }

  /// HTML to plain text: tags dropped, common entities decoded, spaces
  /// tidied. Plain text comes back tidied.
  static String plainText(String body) {
    var t = body
        .replaceAll(RegExp(r'<(script|style)[^>]*>[\s\S]*?</\1>', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'<br\s*/?>|</(p|div|tr|li|h\d)>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), ' ');
    const entities = {
      '&nbsp;': ' ', '&amp;': '&', '&lt;': '<', '&gt;': '>', '&quot;': '"', '&#39;': "'",
      '&apos;': "'", '&#36;': r'$', '&dollar;': r'$',
    };
    entities.forEach((k, v) => t = t.replaceAll(k, v));
    t = t.replaceAllMapped(RegExp(r'&#(\d+);'), (m) => String.fromCharCode(int.parse(m.group(1)!)));
    return t
        .split('\n')
        .map((l) => l.replaceAll(RegExp(r'[ \t ]+'), ' ').trim())
        .where((l) => l.isNotEmpty)
        .join('\n');
  }
}
