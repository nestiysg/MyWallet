import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../api/api_client.dart';
import '../../../api/finance_api.dart';
import '../../../api/shared_api.dart';
import '../../../routes/app_routes.dart';
import '../../../shared/services/data_change_service.dart';
import '../../../shared/widgets/custom_snackbar.dart';
import '../../finance/controllers/finance_controller.dart';
import '../../finance/models/finance_group_model.dart';
import '../../finance/models/finance_group_summary.dart';
import '../../membership/membership_notice.dart';
import '../models/finance_item_model.dart';
import '../services/carry_forward_service.dart';
import '../models/upcoming_entry.dart';
import '../models/upcoming_occurrence.dart';
import '../../auth/services/auth_service.dart';
import '../../shared_groups/models/shared_models.dart';
import '../../shared_groups/widgets/members_sheet.dart';
import '../../shared_groups/widgets/settle_up_sheet.dart';

enum _SearchField { note, code }

class FinanceItemsController extends GetxController {
  final _api = FinanceApi();

  // ── Pagination ──────────────────────────────────────────────
  static const int pageSize = 30;
  int _offset = 0;
  String _activeSearchTerm = '';
  _SearchField _activeSearchField = _SearchField.note;
  final hasMore = true.obs;
  final isLoadingMore = false.obs;

  // ── State ────────────────────────────────────────────────────
  final isLoading = false.obs;
  final isLoadingSummary = false.obs;
  final items = <FinanceItemModel>[].obs;
  final searchQuery = ''.obs;

  final group = Rxn<FinanceGroupModel>();

  /// Last cycle's balance for the carry-forward card (budget groups that reset).
  final carry = Rxn<CarryForwardState>();
  final carryBusy = false.obs;

  /// A past period viewed by the group's own cycle: its balance carried
  /// forward to the next one (+ left over, − overspend), and where to.
  final carriedOut = Rxn<double>();
  String carriedTo = '';

  /// A shared group's people, balances and how to settle up.
  final shared = Rxn<SharedGroupDetails>();
  final _sharedApi = SharedApi();

  int get myId => Get.isRegistered<AuthService>() ? Get.find<AuthService>().user.value?.id ?? 0 : 0;

  /// A person's name in this shared group ("You" for this user).
  String nameOf(int? id) {
    if (id == null) return 'Someone';
    if (id == myId) return 'You';
    return shared.value?.nameOf(id) ?? group.value?.member(id)?.name ?? 'Someone';
  }
  final periodSpent = 0.0.obs;
  final periodCount = 0.obs;
  // Real, future-dated financeItems for this group — distinct from
  // `items`, which is bounded to the selected period's "to-date" range
  // and so never includes anything dated after today. See
  // fetchUpcomingItems.
  final upcomingItems = <FinanceItemModel>[].obs;

  // ── Controllers ──────────────────────────────────────────────
  final searchController = TextEditingController();

  // ── Route parameters ─────────────────────────────────────────
  late String groupId;
  late String groupName;

  Worker? _periodWorker;
  Worker? _periodOffsetWorker;

  // The date range (and item list) follow the period selected on the
  // main Finance page, kept alive as a singleton by HomeBinding.
  FinanceController? get _financeController =>
      Get.isRegistered<FinanceController>()
      ? Get.find<FinanceController>()
      : null;

  FinancePeriod get selectedPeriod =>
      _financeController?.period.value ?? FinancePeriod.monthly;

  (DateTime, DateTime) get _selectedRange => selectedPeriod.range(
    offset: _financeController?.periodOffset.value ?? 0,
  );

  // group.limitAmount rescaled to the currently-selected reporting
  // period: the group card's own figure (which knows the group's first
  // transaction, for All), or worked out here until that has loaded.
  double scaledLimit(FinanceGroupModel g) =>
      budgetSummary?.scaledLimit ??
      g.scaledLimitAmount(period: selectedPeriod, periodStart: _selectedRange.$1);

  /// This group's card on the Expenses or Income tab, with its real budget and
  /// warning state (see FinanceGroupSummary). Null until it has loaded.
  FinanceGroupSummary? get budgetSummary => _financeController?.groupSummaries
      .firstWhereOrNull((s) => s.group.id == groupId);

  // This group's not-yet-occurred recurring transactions for the rest
  // of the currently-selected period — empty when viewing a past
  // period or an already-elapsed custom range (see
  // FinanceController.upcomingOccurrencesForGroup / upcomingCutoff).
  List<UpcomingOccurrence> get upcomingOccurrences {
    final currentGroup = group.value;
    final financeController = _financeController;
    if (currentGroup == null || financeController == null) return [];
    return financeController.upcomingOccurrencesForGroup(currentGroup.id);
  }

  // Real future-dated items and projected recurring occurrences,
  // merged and sorted by date — everything the "Upcoming" section
  // renders. Real items stay editable/deletable (they have a doc);
  // occurrences are view-only.
  List<UpcomingEntry> get upcomingEntries {
    final entries = <UpcomingEntry>[
      for (final item in upcomingItems) UpcomingEntryItem(item),
      for (final occurrence in upcomingOccurrences)
        UpcomingEntryOccurrence(occurrence),
    ];
    entries.sort((a, b) => a.date.compareTo(b.date));
    return entries;
  }

  // Total of everything upcoming (real + projected) — folded into the
  // budget banner so it warns about a budget headed over, not just one
  // that's already over.
  double get upcomingTotal =>
      upcomingItems.fold(0.0, (total, item) => total + item.amount) +
      upcomingOccurrences.fold(0.0, (total, o) => total + o.amount);

  @override
  void onInit() {
    super.onInit();
    groupId = Get.parameters['groupId'] ?? '';
    groupName = Uri.decodeComponent(Get.parameters['groupName'] ?? 'Group');

    if (groupId.isEmpty) {
      customSnackBar(text: 'This group could not be opened.', type: SnackBarType.error);
      Get.back();
      return;
    }

    fetchGroupSummary();
    fetchItems();
    fetchUpcomingItems();

    // Re-fetch whenever the period selected on the main Finance page
    // changes, so this page always reflects the same range.
    final financeController = _financeController;
    if (financeController != null) {
      _periodWorker = ever(financeController.period, (_) => refresh());
      _periodOffsetWorker = ever(
        financeController.periodOffset,
        (_) => refresh(),
      );
    }
  }

  @override
  void onClose() {
    searchController.dispose();
    _periodWorker?.dispose();
    _periodOffsetWorker?.dispose();
    super.onClose();
  }

  Future<void> fetchGroupSummary() async {
    if (groupId.isEmpty) return;

    try {
      isLoadingSummary.value = true;

      final (start, end) = _selectedRange;
      final results = await Future.wait([
        _api.groups(),
        _api.items(groupId: groupId, start: start, end: end, limit: 1),
      ]);
      final groups = results[0] as List<FinanceGroupModel>;
      final page = results[1] as FinanceItemsPage;

      final match = groups.where((g) => g.id == groupId);
      if (match.isNotEmpty) group.value = match.first;
      if (group.value?.shared ?? false) await fetchShared();
      periodSpent.value = page.total;
      periodCount.value = page.count;
      unawaited(fetchCarry());
      unawaited(_fetchCarriedOut(start));
    } catch (_) {
      // Keep previous values if the summary fails to load.
    } finally {
      isLoadingSummary.value = false;
    }
  }

  // Real financeItems dated after now, up through upcomingCutoff —
  // the counterpart to upcomingOccurrences, but for one-off
  // transactions someone has already logged ahead of time rather than
  // projected from a recurring rule. `items`/fetchItems can't surface
  // these itself: the selected period's range is always "to-date"
  // (see FinancePeriod.range), so a future date never falls inside
  // it. Same gating as upcomingOccurrences — works for whichever
  // period is selected (weekly/monthly/yearly/custom), as long as
  // it's the current, still-in-progress one.
  Future<void> fetchUpcomingItems() async {
    final financeController = _financeController;
    if (groupId.isEmpty || financeController == null) {
      upcomingItems.clear();
      return;
    }
    final cutoff = financeController.upcomingCutoff;
    if (cutoff == null) {
      upcomingItems.clear();
      return;
    }

    try {
      upcomingItems.assignAll(
        await _api.upcoming(groupId: groupId, until: cutoff),
      );
    } catch (_) {
      // Keep previous values if this fails to load.
    }
  }

  Future<void> fetchItems({bool refresh = true}) async {
    if (groupId.isEmpty) return;

    try {
      if (refresh) {
        isLoading.value = true;
        _offset = 0;
        hasMore.value = true;
        items.clear();
      }

      // An active search spans all time rather than just the selected
      // period (same as before nestiy.com).
      final searching = _activeSearchTerm.isNotEmpty;
      final (start, end) = _selectedRange;
      final page = await _api.items(
        groupId: groupId,
        start: searching ? null : start,
        end: searching ? null : end,
        q: _activeSearchTerm,
        byCode: _activeSearchField == _SearchField.code,
        offset: _offset,
        limit: pageSize,
      );
      final fetched = page.items;

      if (refresh) {
        items.assignAll(fetched);
      } else {
        items.addAll(fetched);
      }
      _offset += fetched.length;

      hasMore.value = fetched.length == pageSize;
    } catch (e) {
      debugPrint('Error fetching items: $e');
      customSnackBar(text: 'Failed to load items', type: SnackBarType.error);
    } finally {
      isLoading.value = false;
    }
  }

  void onSearchTap() {
    final raw = searchController.text.trim();
    final normalized = raw.toLowerCase();

    searchQuery.value = normalized;
    _activeSearchTerm = normalized;
    _activeSearchField = _detectSearchField(raw);

    fetchItems(refresh: true);
  }

  void onClearSearch() {
    searchController.clear();
    searchQuery.value = '';
    _activeSearchTerm = '';
    _activeSearchField = _SearchField.note;
    fetchItems(refresh: true);
  }

  _SearchField _detectSearchField(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return _SearchField.note;

    final looksLikeCode =
        trimmed.startsWith('#') ||
        trimmed.toUpperCase().startsWith('FTX-') ||
        trimmed.contains('-');

    return looksLikeCode ? _SearchField.code : _SearchField.note;
  }

  Future<void> loadMore() async {
    if (!hasMore.value || isLoadingMore.value) return;

    isLoadingMore.value = true;
    try {
      await fetchItems(refresh: false);
    } finally {
      isLoadingMore.value = false;
    }
  }

  @override
  Future<void> refresh() async {
    await Future.wait([
      fetchItems(refresh: true),
      fetchGroupSummary(),
      fetchUpcomingItems(),
    ]);
  }

  /// The carry-forward card shows only on the latest period, viewed by the
  /// group's own cycle (a monthly budget under Monthly, this month).
  bool get carryVisible {
    final g = group.value;
    final fc = _financeController;
    if (g == null || fc == null || fc.periodOffset.value != 0) return false;
    return CarryForwardService.matchesView(g, fc.period.value);
  }

  /// Loads last cycle's balance (and adds it first when the group carries forward automatically).
  Future<void> fetchCarry() async {
    final g = group.value;
    final service = CarryForwardService.maybe;
    if (g == null || service == null || !CarryForwardService.appliesTo(g)) {
      carry.value = null;
      return;
    }
    try {
      // Automatic: last cycle's balance comes in as a transaction; show it in the list.
      if (await service.runAuto([g])) {
        unawaited(fetchItems());
        unawaited(fetchUpcomingItems());
      }
      carry.value = await service.state(g);
    } catch (_) {
      // Offline: no card this time.
    }
  }

  Future<void> _fetchCarriedOut(DateTime start) async {
    final g = group.value;
    final service = CarryForwardService.maybe;
    final offset = _financeController?.periodOffset.value ?? 0;
    if (g == null || service == null || offset >= 0 || !CarryForwardService.matchesView(g, selectedPeriod)) {
      carriedOut.value = null;
      return;
    }
    try {
      carriedTo = CarryForwardService.nextName(g, start);
      carriedOut.value = await service.carriedOut(g, start);
    } catch (_) {
      carriedOut.value = null;
    }
  }

  /// "Add to this month": last month's balance goes onto this month's budget.
  Future<void> addCarry() => _carryAction((s, g) => s.add(g, carry.value!));

  /// Takes it back off.
  Future<void> undoCarry() => _carryAction((s, g) => s.undo(carry.value!));

  /// Carry forward automatically every cycle.
  Future<void> setCarryAuto(bool on) => _carryAction((s, g) => s.setAuto(g, on));

  Future<void> _carryAction(Future<void> Function(CarryForwardService, FinanceGroupModel) action) async {
    final g = group.value;
    final service = CarryForwardService.maybe;
    if (g == null || service == null || carry.value == null || carryBusy.value) return;
    carryBusy.value = true;
    try {
      await action(service, g);
      carry.value = await service.state(g);
      // The new (or removed) transaction in this group's list and totals.
      unawaited(refresh());
    } on ApiException catch (e) {
      if (e.isLimitReached) {
        showMembershipNotice(e);
      } else {
        customSnackBar(text: e.message, type: SnackBarType.error);
      }
    } catch (_) {
      customSnackBar(text: 'Couldn’t carry it forward. Please try again.', type: SnackBarType.error);
    } finally {
      carryBusy.value = false;
    }
  }

  void onEditGroupTap() {
    final currentGroup = group.value;
    if (currentGroup == null) return;

    Get.toNamed(Routes.CREATE_FINANCE_GROUP, arguments: currentGroup)?.then((
      result,
    ) {
      if (result == true) {
        fetchGroupSummary();
      }
    });
  }

  void onAddItemTap() {
    FocusManager.instance.primaryFocus?.unfocus();
    Get.toNamed(
      Routes.ADD_FINANCE_ITEM,
      arguments: {
        'groupId': groupId,
        if (group.value != null) 'type': group.value!.type,
      },
    )?.then((result) {
      FocusManager.instance.primaryFocus?.unfocus();
      if (result == true) {
        fetchItems(refresh: true);
        fetchGroupSummary();
        fetchUpcomingItems();
      }
    });
  }

  void onItemTap(FinanceItemModel item) => _openItem(item);

  /// Opens the transaction with sharing on: who, how it's split, then send the link.
  void onItemShare(FinanceItemModel item) => _openItem(item, share: true);

  void _openItem(FinanceItemModel item, {bool share = false}) {
    FocusManager.instance.primaryFocus?.unfocus();
    Get.toNamed(Routes.ADD_FINANCE_ITEM, arguments: share ? {'item': item, 'share': true} : item)?.then((result) {
      // Coming back never reopens the keyboard on the search box.
      FocusManager.instance.primaryFocus?.unfocus();
      if (result == true) {
        fetchItems(refresh: true);
        fetchGroupSummary();
        fetchUpcomingItems();
      }
    });
  }

  // [stopRecurring] additionally stops the underlying recurring rule
  // (if any) so no further occurrences get generated — every
  // past-generated transaction is left exactly as it is either way;
  // only future generation is affected. nestiy.com also removes the
  // bill photo.
  Future<void> deleteItem(FinanceItemModel item, {bool stopRecurring = false}) async {
    try {
      await _api.deleteItem(
        item.id,
        stopRecurring: stopRecurring && item.recurringRuleId != null,
      );
      items.removeWhere((i) => i.id == item.id);
      upcomingItems.removeWhere((i) => i.id == item.id);

      customSnackBar(text: 'Item deleted successfully.');
      await fetchGroupSummary();

      Get.find<DataChangeService>().notifyDataChanged();
    } catch (_) {
      customSnackBar(text: 'Failed to delete item.', type: SnackBarType.error);
    }
  }

  // ── Shared groups ─────────────────────────────────────────────
  Future<void> fetchShared() async {
    try {
      final details = await _sharedApi.group(groupId);
      shared.value = details;
      group.value = details.group;
    } catch (_) {
      // Keep what's shown.
    }
  }

  void _applyShared(SharedGroupDetails details) {
    shared.value = details;
    group.value = details.group;
    if (Get.isRegistered<FinanceController>()) Get.find<FinanceController>().updateGroup(details.group);
  }

  /// Members, the invitation, emails, leaving or removing people.
  Future<void> openMembers() async {
    final details = shared.value;
    if (details == null) return;
    final result = await MembersSheet.show(details, onChanged: _applyShared, onEditGroup: onEditGroupTap);
    if (result == MembersSheetResult.left) {
      Get.find<DataChangeService>().notifyDataChanged();
      Get.back();
    }
  }

  /// Who pays whom to settle up, and recording a payment.
  Future<void> openSettleUp() async {
    final details = shared.value;
    if (details == null) return;
    final paid = await SettleUpSheet.show(details, nameOf: nameOf, onSettle: (from, to, amount) async {
      try {
        _applyShared(await _sharedApi.settle(groupId, fromUserId: from, toUserId: to, amount: amount));
        return true;
      } on ApiException catch (e) {
        customSnackBar(text: e.message, type: SnackBarType.error);
        return false;
      }
    });
    if (paid == true) {
      customSnackBar(text: 'Payment recorded.');
      fetchItems(refresh: true);
      Get.find<DataChangeService>().notifyDataChanged();
    }
  }
}
