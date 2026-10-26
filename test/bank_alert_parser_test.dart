import 'package:flutter_test/flutter_test.dart';
import 'package:my_wallet/modules/bank_mail/models/auto_transaction.dart';
import 'package:my_wallet/modules/bank_mail/models/bank_alert_parser.dart';
import 'package:my_wallet/modules/bank_mail/services/bank_mail_service.dart';

void main() {
  group('BankAlertParser', () {
    test('a card purchase', () {
      final p = BankAlertParser.parse(
        subject: 'Card Transaction Alert',
        body: 'Dear Customer, a transaction of SGD 25.80 was made with your card ending 1234 '
            'at COLD STORAGE on 25 Oct 2026 14:02 SGT. If unauthorised, call us.',
      )!;
      expect(p.amount, 25.80);
      expect(p.currency, 'SGD');
      expect(p.isIncome, isFalse);
      expect(p.merchant, 'COLD STORAGE');
    });

    test('a transfer out with a thousands separator', () {
      final p = BankAlertParser.parse(
        subject: 'iBanking Alerts',
        body: r'<p>You have sent <b>S$1,250.00</b> to JOHN TAN via PayNow on 24 Oct.</p>',
      )!;
      expect(p.amount, 1250);
      expect(p.currency, 'SGD');
      expect(p.isIncome, isFalse);
      expect(p.merchant, 'JOHN TAN');
    });

    test('money received', () {
      final p = BankAlertParser.parse(
        subject: 'You have received money',
        body: 'SGD 3,000.00 has been credited to your account ending 5678 from ACME PTE LTD.',
      )!;
      expect(p.amount, 3000);
      expect(p.isIncome, isTrue);
      expect(p.merchant, 'ACME PTE LTD');
    });

    test('amount written after the number', () {
      final p = BankAlertParser.parse(
        subject: 'Payment made',
        body: 'Payment of 45.10 SGD to SP SERVICES was successful.',
      )!;
      expect(p.amount, 45.10);
      expect(p.currency, 'SGD');
      expect(p.isIncome, isFalse);
      expect(p.merchant, 'SP SERVICES');
    });

    test('one-time passwords and emails without an amount are not transactions', () {
      expect(BankAlertParser.parse(subject: 'Your OTP', body: 'Use 123456 for SGD 10.00 payment'), isNull);
      expect(BankAlertParser.parse(subject: 'Your statement is ready', body: 'View it in the app.'), isNull);
      expect(BankAlertParser.parse(subject: 'Hello', body: 'No money here.'), isNull);
    });

    test('HTML is turned into text', () {
      expect(
        BankAlertParser.plainText('<div>Amount:&nbsp;<b>SGD&nbsp;9.90</b></div><style>.x{}</style>'),
        'Amount: SGD 9.90',
      );
    });
  });

  test('bank senders match an address, or any address at a domain', () {
    const senders = ['alerts@ocbc.com', 'dbs.com'];
    expect(BankMailService.isFromBank('alerts@ocbc.com', senders), isTrue);
    expect(BankMailService.isFromBank('other@ocbc.com', senders), isFalse);
    expect(BankMailService.isFromBank('ibanking.alert@dbs.com', senders), isTrue);
    expect(BankMailService.isFromBank('x@notify.dbs.com', senders), isTrue);
    expect(BankMailService.isFromBank('x@fakedbs.com', senders), isFalse);
  });

  test('the usual email server is suggested', () {
    expect(BankMailService.suggestHost('me@gmail.com'), 'imap.gmail.com');
    expect(BankMailService.suggestHost('me@icloud.com'), 'imap.mail.me.com');
    expect(BankMailService.suggestHost('me@company.sg'), 'imap.company.sg');
  });

  test('a found transaction is kept across app restarts', () {
    final t = AutoTransaction(
      id: '<a@b>', amount: 25.8, isIncome: false, date: DateTime(2026, 10, 25, 14, 2),
      sender: 'ibanking.alert@dbs.com', subject: 'Card Transaction Alert', currency: 'SGD', merchant: 'COLD STORAGE',
    );
    final back = AutoTransaction.fromJson(t.toJson());
    expect(back.amount, 25.8);
    expect(back.merchant, 'COLD STORAGE');
    expect(back.date, t.date);
    expect(back.note, 'COLD STORAGE');
  });
}
