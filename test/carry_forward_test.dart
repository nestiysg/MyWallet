// Carry forward (owner, Dec 2026): last cycle's balance comes into this cycle as a transaction.
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:my_wallet/api/finance_api.dart';
import 'package:my_wallet/modules/finance/models/finance_group_model.dart';
import 'package:my_wallet/modules/finance_items/models/finance_item_model.dart';
import 'package:my_wallet/modules/finance_items/services/carry_forward_service.dart';
import 'package:my_wallet/shared/services/data_change_service.dart';
import 'package:my_wallet/shared/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A group's transactions in memory: (date, amount, note).
class _FakeApi extends FinanceApi {
  _FakeApi(this.groupList);
  final List<FinanceGroupModel> groupList;
  final stored = <FinanceItemModel>[];
  var _next = 0;

  FinanceItemModel _item(DateTime date, double amount, String? note) => FinanceItemModel.fromJson({
    'id': 'i${_next++}',
    'itemCode': 'FTX-$_next',
    'type': 'expenses',
    'groupId': 'g1',
    'groupName': 'Food',
    'currency': 'SGD',
    'amount': amount,
    'note': note,
    'date': date.millisecondsSinceEpoch,
    'isRecurring': false,
  });

  void spend(DateTime date, double amount) => stored.add(_item(date, amount, 'Lunch'));

  @override
  Future<List<FinanceGroupModel>> groups() async => groupList;

  @override
  Future<FinanceItemsPage> items({
    required String groupId,
    DateTime? start,
    DateTime? end,
    String q = '',
    bool byCode = false,
    int offset = 0,
    int limit = 20,
  }) async {
    final found = stored
        .where((i) => !i.date.isBefore(start!) && !i.date.isAfter(end!))
        .where((i) => q.isEmpty || (i.note ?? '').toLowerCase().startsWith(q.toLowerCase()))
        .toList();
    final total = found.fold(0.0, (t, i) => t + i.amount);
    return FinanceItemsPage(items: found.take(limit).toList(), total: total, count: found.length);
  }

  @override
  Future<FinanceItemModel> saveItem({
    String? id,
    String? itemCode,
    required String groupId,
    required double amount,
    String? note,
    required DateTime date,
    required bool isRecurring,
    BudgetResetFrequency? recurringFrequency,
    String? photoId,
    bool fromBankEmail = false,
    bool reversed = false,
    int? paidBy,
    Map<String, dynamic>? split,
  }) async {
    final item = _item(date, reversed ? -amount : amount, note);
    stored.add(item);
    return item;
  }

  @override
  Future<void> deleteItem(String id, {bool stopRecurring = false}) async => stored.removeWhere((i) => i.id == id);
}

FinanceGroupModel _group({
  BudgetResetFrequency reset = BudgetResetFrequency.monthly,
  double limit = 500,
  bool shared = false,
  FinanceGroupType type = FinanceGroupType.expenses,
}) => FinanceGroupModel(
  id: 'g1',
  groupCode: 'FGR-g1',
  name: 'Food',
  type: type,
  currency: 'SGD',
  limitAmount: limit,
  resetFrequency: reset,
  shared: shared,
  createdAt: DateTime(2020),
  updatedAt: DateTime(2020),
);

void main() {
  late CarryForwardService service;
  final (previous, current) = CarryForwardService.cycles(BudgetResetFrequency.monthly);
  final inPrevious = previous.add(const Duration(days: 3));

  setUp(() async {
    Get.reset();
    SharedPreferences.setMockInitialValues({});
    await Get.putAsync<StorageService>(() => StorageService().init());
    Get.put(DataChangeService());
    service = Get.put(CarryForwardService().init());
  });

  test('only expense budgets that reset weekly, monthly or yearly, in the user\'s own groups', () {
    expect(CarryForwardService.appliesTo(_group()), isTrue);
    expect(CarryForwardService.appliesTo(_group(reset: BudgetResetFrequency.none)), isFalse);
    expect(CarryForwardService.appliesTo(_group(reset: BudgetResetFrequency.daily)), isFalse);
    expect(CarryForwardService.appliesTo(_group(limit: 0)), isFalse);
    expect(CarryForwardService.appliesTo(_group(shared: true)), isFalse);
    expect(CarryForwardService.appliesTo(_group(type: FinanceGroupType.income)), isFalse);
  });

  test('a leftover comes in as "+ Cash in" today, the budget stays, Undo deletes it', () async {
    final g = _group();
    final api = _FakeApi([g])..spend(inPrevious, 380);
    service.api = api;
    final s = (await service.state(g))!;
    expect(s.balance, 120);
    expect(s.isCarried, isFalse);

    await service.add(g, s);
    final added = api.stored.last;
    expect(added.amount, -120); // cash in
    expect(added.note, startsWith('Carried forward from '));
    final today = DateTime.now();
    expect(DateTime(added.date.year, added.date.month, added.date.day), DateTime(today.year, today.month, today.day));
    expect(g.limitAmount, 500);

    final after = (await service.state(g))!;
    expect(after.carried, 120);

    await service.undo(after);
    expect(api.stored.where((i) => (i.note ?? '').startsWith('Carried')), isEmpty);
    expect((await service.state(g))!.isCarried, isFalse);
  });

  test('an overspend comes in as a spend', () async {
    final g = _group();
    final api = _FakeApi([g])..spend(inPrevious, 530);
    service.api = api;
    final s = (await service.state(g))!;
    expect(s.balance, -30);
    await service.add(g, s);
    expect(api.stored.last.amount, 30);
    expect((await service.state(g))!.carried, -30);
  });

  test('last cycle\'s own carry transaction counts in its balance', () async {
    final g = _group();
    final api = _FakeApi([g])
      ..spend(inPrevious, 550)
      ..stored.add(FinanceItemModel.fromJson({
        'id': 'c0', 'itemCode': 'FTX-c0', 'type': 'expenses', 'groupId': 'g1', 'groupName': 'Food',
        'currency': 'SGD', 'amount': -100, 'note': 'Carried forward from earlier',
        'date': previous.add(const Duration(hours: 12)).millisecondsSinceEpoch, 'isRecurring': false,
      }));
    service.api = api;
    expect((await service.state(g))!.balance, 50); // 500 − (550 − 100)
  });

  test('automatic: one transaction on the day the budget reset, and the setting is kept', () async {
    final g = _group();
    final api = _FakeApi([g])..spend(inPrevious, 300);
    service.api = api;
    await service.setAuto(g, true);
    final carries = api.stored.where((i) => (i.note ?? '').startsWith('Carried')).toList();
    expect(carries, hasLength(1));
    expect(carries.single.amount, -200);
    expect(DateTime(carries.single.date.year, carries.single.date.month, carries.single.date.day), current);
    expect(Get.find<StorageService>().getStringList(CarryForwardService.autoKey), ['g1']);

    await service.runAutoAll();
    expect(api.stored.where((i) => (i.note ?? '').startsWith('Carried')), hasLength(1));

    await service.setAuto(g, false);
    expect(service.isAuto('g1'), isFalse);
  });

  test('last month shows what was carried out of it, and where to', () async {
    final g = _group();
    final api = _FakeApi([g])..spend(inPrevious, 380);
    service.api = api;
    expect(await service.carriedOut(g, previous), isNull);
    await service.add(g, (await service.state(g))!);
    expect(await service.carriedOut(g, previous), 120);
    // This month's balance isn't carried yet (next month hasn't begun).
    expect(await service.carriedOut(g, current), isNull);
    expect(CarryForwardService.nextName(g, DateTime(2026, 11)), 'December');
    expect(CarryForwardService.nextName(g, DateTime(2026, 11), short: true), 'Dec');
  });

  test('the card names the months: last month and this one', () {
    CarryForwardState st(DateTime prev, DateTime cur, [BudgetResetFrequency f = BudgetResetFrequency.monthly]) =>
        CarryForwardState(frequency: f, previousStart: prev, currentStart: cur, balance: 0);
    final nov = st(DateTime(2026, 11), DateTime(2026, 12));
    expect(nov.lastName, 'November');
    expect(nov.thisName, 'December');
    expect(nov.thisShort, 'Dec');
    final dec = st(DateTime(2025, 12), DateTime(2026, 1));
    expect(dec.lastName, 'December 2025');
    expect(dec.thisShort, 'Jan 2026');
    expect(st(DateTime(2025), DateTime(2026), BudgetResetFrequency.yearly).lastName, '2025');
    expect(st(DateTime(2026, 11, 23), DateTime(2026, 11, 30), BudgetResetFrequency.weekly).lastName, 'Week of 23 Nov');
  });
}
