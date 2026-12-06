import 'dart:async';
import 'dart:convert';

import 'package:get/get.dart';

import '../../../api/api_client.dart';
import '../../../shared/services/storage_service.dart';
import '../../auth/services/auth_service.dart';
import '../../finance/models/finance_group_model.dart';

/// A quick label above a transaction's info: its words and icon
/// (`assets/finance_categories/<icon>.svg`).
class QuickLabel {
  const QuickLabel(this.label, this.icon);

  final String label;
  final String icon;

  Map<String, dynamic> toJson() => {'label': label, 'icon': icon};

  static QuickLabel? fromJson(Object? j) {
    if (j is! Map) return null;
    final label = (j['label'] as String?)?.trim() ?? '';
    if (label.isEmpty) return null;
    return QuickLabel(label, (j['icon'] as String?) ?? 'wallet');
  }

  @override
  bool operator ==(Object other) => other is QuickLabel && other.label == label && other.icon == icon;

  @override
  int get hashCode => Object.hash(label, icon);
}

/// The user's quick labels, per type: the defaults until they change them.
/// Saved with the account on nestiy.com (finance.php labels, website v94)
/// and kept on the phone too, so they show at once and work offline or
/// with an older website (then they're sent once the website has v94).
class QuickLabelsService extends GetxService {
  static const maxLabels = 40;
  static const maxLength = 30;

  static const defaultExpenses = [
    QuickLabel('Dining', 'fastfood'),
    QuickLabel('Drinks', 'coffee'),
    QuickLabel('Groceries', 'groceries'),
    QuickLabel('Shopping', 'shopping'),
    QuickLabel('Baby', 'toys'),
    QuickLabel('Supplies', 'laundry'),
    QuickLabel('Transport', 'transport'),
    QuickLabel('Fuel', 'fuel'),
    QuickLabel('Bills', 'electricity'),
    QuickLabel('Health', 'medical'),
    QuickLabel('Fun', 'movie'),
    QuickLabel('Gift', 'gift'),
  ];

  static const defaultIncome = [
    QuickLabel('Salary', 'income'),
    QuickLabel('Bonus', 'wallet'),
    QuickLabel('Refund', 'creditcard'),
    QuickLabel('Interest', 'investments'),
    QuickLabel('Gift', 'gift'),
    QuickLabel('Sale', 'shopping'),
  ];

  static List<QuickLabel> defaultsOf(FinanceGroupType type) =>
      type == FinanceGroupType.income ? defaultIncome : defaultExpenses;

  final expenses = <QuickLabel>[...defaultExpenses].obs;
  final income = <QuickLabel>[...defaultIncome].obs;

  /// The quick label a transaction's note starts with ("Baby" or "Baby · milk"), if any.
  QuickLabel? labelOf(String? note, FinanceGroupType type) {
    final text = (note ?? '').trim();
    if (text.isEmpty) return null;
    QuickLabel? best;
    for (final p in [...of(type), ...of(type == FinanceGroupType.income ? FinanceGroupType.expenses : FinanceGroupType.income)]) {
      if (text == p.label || text.startsWith('${p.label} · ')) {
        if (best == null || p.label.length > best.label.length) best = p;
      }
    }
    return best;
  }

  RxList<QuickLabel> of(FinanceGroupType type) => type == FinanceGroupType.income ? income : expenses;

  StorageService get _storage => Get.find<StorageService>();
  int? get _uid => Get.isRegistered<AuthService>() ? Get.find<AuthService>().user.value?.id : null;

  static String _name(FinanceGroupType type) => type == FinanceGroupType.income ? 'income' : 'expenses';
  String _key(FinanceGroupType type) => 'quick_labels_${_uid}_${_name(type)}';
  String _pendingKey(FinanceGroupType type) => 'quick_labels_pending_${_uid}_${_name(type)}';

  QuickLabelsService init({bool sync = true}) {
    _loadCache();
    if (Get.isRegistered<AuthService>()) {
      ever(Get.find<AuthService>().user, (_) {
        _loadCache();
        if (sync) unawaited(refreshFromServer());
      });
    }
    if (sync) unawaited(refreshFromServer());
    return this;
  }

  void _loadCache() {
    for (final type in [FinanceGroupType.expenses, FinanceGroupType.income]) {
      final cached = _uid == null ? null : _decode(_storage.getString(_key(type)));
      of(type).assignAll(cached ?? defaultsOf(type));
    }
  }

  static List<QuickLabel>? _decode(String? raw) {
    if (raw == null) return null;
    try {
      final list = jsonDecode(raw);
      if (list is! List) return null;
      return [for (final j in list) ?QuickLabel.fromJson(j)];
    } catch (_) {
      return null;
    }
  }

  /// The account's labels from nestiy.com; changes made while it couldn't
  /// be reached are sent now.
  Future<void> refreshFromServer() async {
    if (_uid == null || !Get.isRegistered<ApiClient>()) return;
    try {
      final r = await Get.find<ApiClient>().get('finance', 'labels');
      final labels = (r['labels'] as Map?) ?? const {};
      for (final type in [FinanceGroupType.expenses, FinanceGroupType.income]) {
        if (_storage.getBool(_pendingKey(type)) == true) {
          await _send(type);
          continue;
        }
        final server = labels[_name(type)];
        final list = server is List ? [for (final j in server) ?QuickLabel.fromJson(j)] : defaultsOf(type);
        of(type).assignAll(list);
        await _storage.setString(_key(type), jsonEncode([for (final l in list) l.toJson()]));
      }
    } on ApiException {
      // Offline, or a website before v94: the phone's copy stays.
    }
  }

  /// Saves [labels] as the [type]'s quick labels.
  Future<void> save(FinanceGroupType type, List<QuickLabel> labels) async {
    of(type).assignAll(labels.take(maxLabels));
    if (_uid == null) return;
    await _storage.setString(_key(type), jsonEncode([for (final l in of(type)) l.toJson()]));
    await _storage.setBool(_pendingKey(type), true);
    await _send(type);
  }

  Future<void> _send(FinanceGroupType type) async {
    if (!Get.isRegistered<ApiClient>()) return;
    try {
      await Get.find<ApiClient>().post('finance', 'labels_save', {
        'type': _name(type),
        'labels': [for (final l in of(type)) l.toJson()],
      });
      await _storage.remove(_pendingKey(type));
    } on ApiException {
      // Sent next time the app opens.
    }
  }

  /// Adds a label at the end; false when it's already there.
  Future<bool> add(FinanceGroupType type, QuickLabel label) async {
    final list = of(type);
    if (list.any((l) => l.label.toLowerCase() == label.label.toLowerCase())) return false;
    await save(type, [...list, label]);
    return true;
  }

  Future<void> resetToDefaults(FinanceGroupType type) => save(type, defaultsOf(type));
}
