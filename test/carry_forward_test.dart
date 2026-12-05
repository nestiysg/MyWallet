// Carry forward (owner, Dec 2026): last cycle's budget balance into this cycle.
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:my_wallet/api/finance_api.dart';
import 'package:my_wallet/modules/finance/models/finance_group_model.dart';
import 'package:my_wallet/modules/finance_items/services/carry_forward_service.dart';
import 'package:my_wallet/shared/services/data_change_service.dart';
import 'package:my_wallet/shared/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Spent per cycle start (yyyy-mm-dd of the range's start).
class _FakeApi extends FinanceApi {
  _FakeApi(this.spent, this.groupList);
  final Map<DateTime, double> spent;
  final List<FinanceGroupModel> groupList;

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
    final total = spent[start] ?? 0;
    return FinanceItemsPage(items: const [], total: total, count: total == 0 ? 0 : 3);
  }
}

FinanceGroupModel _group({
  String id = 'g1',
  BudgetResetFrequency reset = BudgetResetFrequency.monthly,
  double limit = 500,
  bool shared = false,
  FinanceGroupType type = FinanceGroupType.expenses,
}) => FinanceGroupModel(
  id: id,
  groupCode: 'FGR-$id',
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

  setUp(() async {
    Get.reset();
    SharedPreferences.setMockInitialValues({});
    await Get.putAsync<StorageService>(() => StorageService().init());
    Get.put(DataChangeService());
    service = Get.put(CarryForwardService().init());
  });

  test('only expense budgets that reset, in the user\'s own groups', () {
    expect(CarryForwardService.appliesTo(_group()), isTrue);
    expect(CarryForwardService.appliesTo(_group(reset: BudgetResetFrequency.none)), isFalse);
    expect(CarryForwardService.appliesTo(_group(limit: 0)), isFalse);
    expect(CarryForwardService.appliesTo(_group(shared: true)), isFalse);
    expect(CarryForwardService.appliesTo(_group(type: FinanceGroupType.income)), isFalse);
  });

  test('last cycle\'s left over goes onto this cycle\'s budget, and Undo takes it off', () async {
    final g = _group();
    service.api = _FakeApi({previous: 380}, [g]);
    final s = (await service.state(g))!;
    expect(s.balance, 120);
    expect(s.isCarried, isFalse);

    await service.add(g, s);
    expect(service.extraFor(g, current), 120);
    expect((await service.state(g))!.carried, 120);
    // A view starting mid-cycle (a week of the month) gets none.
    expect(service.extraFor(g, current.add(const Duration(days: 3))), 0);

    await service.undo(g, s);
    expect(service.extraFor(g, current), 0);
  });

  test('an overspend lowers this cycle\'s budget, at most to nothing', () async {
    final g = _group();
    service.api = _FakeApi({previous: 1200}, [g]);
    final s = (await service.state(g))!;
    expect(s.balance, -700);
    await service.add(g, s);
    expect(service.extraFor(g, current), -500);
  });

  test('what was carried into last cycle counts in its balance', () async {
    final g = _group();
    final before = BudgetResetFrequency.monthly.cycleRange(previous.subtract(const Duration(hours: 12))).$1;
    service.api = _FakeApi({before: 400, previous: 550}, [g]);
    // Carry 100 from the cycle before into last cycle by hand.
    service.carried['g1|${previous.year}-${previous.month.toString().padLeft(2, '0')}-01'] = 100;
    final s = (await service.state(g))!;
    expect(s.balance, 50); // 500 + 100 - 550
  });

  test('automatic: adds once per cycle and is kept as a setting', () async {
    final g = _group();
    service.api = _FakeApi({previous: 300}, [g]);
    await service.setAuto(g, true);
    expect(service.extraFor(g, current), 200);
    final storage = Get.find<StorageService>();
    expect(storage.getStringList(CarryForwardService.autoKey), ['g1']);
    expect(storage.getString(CarryForwardService.amountsKey), contains('200'));

    // Running again changes nothing.
    service.api = _FakeApi({previous: 0}, [g]);
    await service.runAutoAll();
    expect(service.extraFor(g, current), 200);

    await service.setAuto(g, false);
    expect(service.isAuto('g1'), isFalse);
  });

  test('the card names the months: last month and this one', () {
    CarryForwardState st(DateTime prev, DateTime cur, [BudgetResetFrequency f = BudgetResetFrequency.monthly]) =>
        CarryForwardState(frequency: f, previousStart: prev, currentStart: cur, balance: 0);
    final nov = st(DateTime(2026, 11), DateTime(2026, 12));
    expect(nov.lastName, 'November');
    expect(nov.thisName, 'December');
    final dec = st(DateTime(2025, 12), DateTime(2026, 1));
    expect(dec.lastName, 'December 2025');
    expect(dec.thisName, 'January 2026');
    final year = st(DateTime(2025), DateTime(2026), BudgetResetFrequency.yearly);
    expect(year.lastName, '2025');
    expect(st(DateTime(2026, 11, 23), DateTime(2026, 11, 30), BudgetResetFrequency.weekly).lastName, 'Week of 23 Nov');
  });
}
