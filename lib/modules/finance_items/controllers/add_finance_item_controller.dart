import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../../api/photo_api.dart';
import '../../../api/api_client.dart';
import '../../../api/finance_api.dart';
import '../../../api/item_share_api.dart';
import '../../expense_share/expense_share_form.dart';
import '../../../shared/services/data_change_service.dart';
import '../../../shared/widgets/custom_snackbar.dart';
import '../../../shared/widgets/nestiy_date_picker.dart';
import '../../finance/models/finance_group_model.dart';
import '../../auth/services/auth_service.dart';
import '../../membership/membership_notice.dart';
import '../../shared_groups/models/shared_models.dart';
import '../models/finance_item_model.dart';

class AddFinanceItemController extends GetxController {
  final _api = FinanceApi();
  final _picker = ImagePicker();

  FinanceItemModel? _editingItem;
  String? _prefillGroupId;
  bool _markedRemoteBillForDeletion = false;

  bool get isEditMode => _editingItem != null;
  String get pageTitle => isEditMode
      ? 'Edit Item'
      : !typeLocked
      ? 'Add Item'
      : type.value == FinanceGroupType.expenses
      ? 'Add Expense'
      : 'Add Income';

  /// Opened from the Expenses or Income tab, or from a group: the type is
  /// set, so the Expenses / Income switch is hidden and only that
  /// type's groups are offered.
  bool typeLocked = false;

  /// Opened from Automatic Transactions (a bank email).
  bool fromBankEmail = false;
  String get submitButtonLabel => sharing ? (isEditMode ? 'Update & share' : 'Save & share') : (isEditMode ? 'Update Item' : 'Save Item');

  /// Sharing this transaction by link (outside shared groups), with its own split.
  final share = ExpenseShareForm();
  bool get sharing => share.on.value && !isShared;
  bool _openShare = false;

  // ── Image upload tuning (matches My Grocery's item photos) ────────────
  static const int _maxImageBytes = 5 * 1024 * 1024; // 5 MB
  static const int _maxOriginalBytes = 25 * 1024 * 1024;
  static const int _compressLongestSide = 1024;
  static const int _compressJpegQuality = 80;

  // ── Form ─────────────────────────────────────────────────────
  final formKey = GlobalKey<FormState>();
  final amountController = TextEditingController();
  final noteController = TextEditingController();

  // ── State ────────────────────────────────────────────────────
  final isLoading = false.obs;
  final isFetchingGroups = false.obs;

  final type = FinanceGroupType.expenses.obs;

  /// The transaction goes the other way from its group: cash in (+) for
  /// expenses, a deduction (-) for income. Saved as a negative amount.
  final reversed = false.obs;

  /// Money coming in (+) rather than going out (-).
  bool get moneyIn => (type.value == FinanceGroupType.income) != reversed.value;
  void setMoneyIn(bool value) => reversed.value = value != (type.value == FinanceGroupType.income);

  // ── Group picker (a grid of the type's groups) ────────────────
  final groups = <FinanceGroupModel>[].obs;
  final selectedGroup = Rxn<FinanceGroupModel>();
  final isGroupError = false.obs;

  // ── Shared groups: who paid, and how it's split ──────────────
  bool get isShared => selectedGroup.value?.shared ?? false;

  /// The signed-in user's Nestiy account ID.
  int get myId => Get.isRegistered<AuthService>() ? Get.find<AuthService>().user.value?.id ?? 0 : 0;

  final paidBy = Rxn<int>();
  final splitMode = SplitMode.equal.obs;

  /// Who shares it, for an equal split.
  final splitIncluded = <int>{}.obs;

  /// Percentages or exact amounts, per person.
  final splitValues = <int, TextEditingController>{};

  /// The amount typed so far (the split's figures follow it).
  final amountValue = 0.0.obs;

  /// Bumped when a percentage or exact amount changes, to redraw the totals.
  final splitTick = 0.obs;

  List<GroupMember> get sharedMembers => selectedGroup.value?.members ?? const [];

  TextEditingController splitValueOf(int userId) => splitValues.putIfAbsent(userId, () {
    final c = TextEditingController();
    c.addListener(() => splitTick.value++);
    return c;
  });

  double _valueOf(int userId) => double.tryParse(splitValues[userId]?.text.trim() ?? '') ?? 0;

  /// Each person's portion as the split stands now (for showing; the
  /// server works out the final cents the same way).
  Map<int, double> get splitPreview {
    splitTick.value; // redraw when values change
    final amount = amountValue.value;
    final out = <int, double>{};
    switch (splitMode.value) {
      case SplitMode.equal:
        final ids = sharedMembers.map((m) => m.id).where(splitIncluded.contains).toList();
        if (ids.isEmpty) return out;
        final cents = (amount * 100).round();
        for (var i = 0; i < ids.length; i++) {
          out[ids[i]] = (cents ~/ ids.length + (i < cents % ids.length ? 1 : 0)) / 100;
        }
      case SplitMode.percent:
        for (final m in sharedMembers) {
          out[m.id] = amount * _valueOf(m.id) / 100;
        }
      case SplitMode.exact:
        for (final m in sharedMembers) {
          out[m.id] = _valueOf(m.id);
        }
    }
    return out;
  }

  /// What's still to split: 100% minus the percentages, or the amount minus
  /// the exact amounts. Zero when it adds up.
  double get splitRemaining {
    splitTick.value;
    return switch (splitMode.value) {
      SplitMode.equal => 0,
      SplitMode.percent => 100 - sharedMembers.fold(0.0, (t, m) => t + _valueOf(m.id)),
      SplitMode.exact => amountValue.value - sharedMembers.fold(0.0, (t, m) => t + _valueOf(m.id)),
    };
  }

  void selectSplitMode(SplitMode mode) {
    if (splitMode.value == mode) return;
    splitMode.value = mode;
    // Start from an even split, so changing one person is easy.
    final n = sharedMembers.length;
    if (n == 0) return;
    for (final m in sharedMembers) {
      final c = splitValueOf(m.id);
      c.text = switch (mode) {
        SplitMode.percent => _trim(100 / n),
        SplitMode.exact => _trim(amountValue.value / n),
        SplitMode.equal => c.text,
      };
    }
  }

  static String _trim(double v) => v.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');

  void toggleSplitMember(int userId) {
    if (!splitIncluded.remove(userId)) splitIncluded.add(userId);
  }

  // A new shared group: paid by you, split equally among everyone.
  void _resetSplit() {
    paidBy.value = sharedMembers.any((m) => m.id == myId) ? myId : (sharedMembers.isEmpty ? null : sharedMembers.first.id);
    splitMode.value = SplitMode.equal;
    splitIncluded
      ..clear()
      ..addAll(sharedMembers.map((m) => m.id));
    for (final c in splitValues.values) {
      c.text = '';
    }
  }

  // Editing: how it was split.
  void _loadSplit(FinanceItemModel item) {
    paidBy.value = item.paidBy;
    splitMode.value = SplitMode.fromName(item.splitMode);
    splitIncluded
      ..clear()
      ..addAll(item.splits.map((s) => s.userId));
    for (final s in item.splits) {
      splitValueOf(s.userId).text = _trim(s.value ?? s.amount.abs());
    }
  }

  /// The split to send, or null with a message when it doesn't add up.
  (Map<String, dynamic>?, String?) _splitPayload() {
    switch (splitMode.value) {
      case SplitMode.equal:
        final ids = sharedMembers.map((m) => m.id).where(splitIncluded.contains).toList();
        if (ids.isEmpty) return (null, 'Choose who shares this.');
        return ({'mode': 'equal', 'members': [for (final id in ids) {'userId': id}]}, null);
      case SplitMode.percent:
        if (splitRemaining.abs() > 0.01) return (null, 'The percentages must add up to 100%.');
      case SplitMode.exact:
        if (splitRemaining.abs() > 0.005) return (null, 'The amounts must add up to the total.');
    }
    return (
      {
        'mode': splitMode.value.name,
        'members': [
          for (final m in sharedMembers)
            if (_valueOf(m.id) > 0) {'userId': m.id, 'value': _valueOf(m.id)},
        ],
      },
      null,
    );
  }

  // Closed groups are left out, unless the transaction is already in one.
  List<FinanceGroupModel> get filteredGroups => groups
      .where((g) => g.type == type.value && (!g.closed || g.id == _editingItem?.groupId))
      .toList();

  // ── Date ─────────────────────────────────────────────────────
  final date = DateTime.now().obs;

  // ── Recurring ────────────────────────────────────────────────
  final isRecurring = false.obs;
  final recurringFrequency = BudgetResetFrequency.monthly.obs;

  // ── Image upload state ───────────────────────────────────────
  final pendingLocalImage = Rxn<File>();
  final remoteImageUrl = RxnString();
  final isImageBusy = false.obs;

  // ── Generated values ─────────────────────────────────────────
  late final String itemCode;

  @override
  void onInit() {
    super.onInit();

    var args = Get.arguments;
    // From a transaction's Share button: open the item with sharing on.
    if (args is Map && args['item'] is FinanceItemModel) {
      _openShare = args['share'] == true;
      args = args['item'];
    }
    if (args is FinanceItemModel) {
      _editingItem = args;
      itemCode = args.itemCode;
      type.value = args.type;
      reversed.value = args.amount < 0;
      amountController.text = args.amount.abs().toStringAsFixed(2);
      noteController.text = args.note ?? '';
      date.value = args.date;
      isRecurring.value = args.isRecurring;
      if (args.recurringFrequency != null) {
        recurringFrequency.value = args.recurringFrequency!;
      }
      if (args.recurringRuleId != null) {
        _syncRecurringToggleWithRule(args.recurringRuleId!);
      }
      remoteImageUrl.value = args.billUrl;
    } else if (args is Map) {
      _prefillGroupId = args['groupId']?.toString();
      if (args['type'] is FinanceGroupType) {
        type.value = args['type'] as FinanceGroupType;
        typeLocked = true;
      }
      // From the Automatic Transactions folder: what the bank email said.
      if (args['amount'] is double) {
        amountController.text = (args['amount'] as double).toStringAsFixed(2);
      }
      if (args['note'] is String) noteController.text = args['note'] as String;
      if (args['date'] is DateTime) date.value = args['date'] as DateTime;
      fromBankEmail = args['source'] == 'bank_email';
      itemCode = _generateItemCode();
    } else {
      itemCode = _generateItemCode();
    }

    _fetchGroups();
  }

  @override
  void onReady() {
    super.onReady();
    amountController.addListener(() => amountValue.value = double.tryParse(amountController.text.trim()) ?? 0);
    amountValue.value = double.tryParse(amountController.text.trim()) ?? 0;
    if (_openShare) share.toggle(true);
    _loadShare();
  }

  /// The link an edited transaction already has (website v99; nothing before).
  Future<void> _loadShare() async {
    final item = _editingItem;
    if (item == null || !Get.isRegistered<ApiClient>()) return;
    try {
      final existing = await ItemShareApi().get(item.id);
      if (existing != null && !isClosed) share.prefill(existing);
    } catch (_) {
      // Not shared, or an older website.
    }
  }

  @override
  void onClose() {
    for (final c in splitValues.values) {
      c.dispose();
    }
    amountController.dispose();
    noteController.dispose();
    share.dispose();
    super.onClose();
  }

  // ── Generates "FTX-XXXX-####" style code (letters-then-digits,
  // matching the finance group code scheme) ────────────────────
  String _generateItemCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    final rng = Random();
    final letters = List.generate(
      4,
      (_) => chars[rng.nextInt(chars.length)],
    ).join();
    final digits = List.generate(4, (_) => rng.nextInt(10)).join();
    return 'FTX-$letters-$digits';
  }

  /// After a group was created from the picker.
  Future<void> reloadGroups() => _fetchGroups();

  // ── Fetch user's finance groups for the picker ────────────────
  Future<void> _fetchGroups() async {
    try {
      isFetchingGroups.value = true;
      final fetched = await _api.groups();
      fetched.sort((a, b) => a.name.compareTo(b.name));
      groups.assignAll(fetched);

      if (isEditMode) {
        onGroupChanged(groups.firstWhereOrNull(
          (g) => g.id == _editingItem!.groupId,
        ));
      } else if ((_prefillGroupId ?? '').isNotEmpty) {
        onGroupChanged(groups.firstWhereOrNull(
          (g) => g.id == _prefillGroupId,
        ));
      }
    } catch (e) {
      debugPrint('Error fetching finance groups: $e');
      customSnackBar(text: 'Failed to load groups.', type: SnackBarType.error);
    } finally {
      isFetchingGroups.value = false;
    }
  }

  // The item's own isRecurring flag is a snapshot from when it was
  // generated/created — it doesn't update if the rule is later
  // stopped from the Recurring Rules page. Check the rule's actual
  // current state so the toggle doesn't show "on" (and silently
  // restart the rule on save) for something already turned off
  // elsewhere. nestiy.com lists only active rules.
  Future<void> _syncRecurringToggleWithRule(String ruleId) async {
    try {
      final rules = await _api.rules();
      isRecurring.value = rules.any((r) => r.id == ruleId);
    } catch (_) {
      // Keep the item's own flag if this lookup fails.
    }
  }

  void selectType(FinanceGroupType value) {
    if (type.value == value) return;
    type.value = value;
    reversed.value = false;
    selectedGroup.value = null;
  }

  void onGroupChanged(FinanceGroupModel? group) {
    final changed = group?.id != selectedGroup.value?.id;
    selectedGroup.value = group;
    if (group != null) isGroupError.value = false;
    if (changed && (group?.shared ?? false)) {
      // Shared groups have no recurring transactions or bill photos.
      isRecurring.value = false;
      if (_editingItem?.groupId == group!.id) {
        _loadSplit(_editingItem!);
      } else {
        _resetSplit();
      }
    }
  }

  String? validateAmount(String? value) {
    if (value == null || value.trim().isEmpty) {
      return ' Amount is required';
    }
    final amount = double.tryParse(value.trim());
    if (amount == null || amount <= 0) {
      return 'Enter a valid amount';
    }
    return null;
  }

  String? validateNote(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Info is required';
    }
    return null;
  }

  Future<void> pickDate(BuildContext context) async {
    final picked = await showNestiyDatePicker(
      context: context,
      initialDate: date.value,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      date.value = picked;
    }
  }

  void toggleRecurring() {
    isRecurring.value = !isRecurring.value;
  }

  void selectSchedule(BudgetResetFrequency value) {
    recurringFrequency.value = value;
  }

  // ── Image: pick + compress (no upload yet) ───────────────────
  Future<void> pickImageFromGallery() => _pickImage(ImageSource.gallery);
  Future<void> pickImageFromCamera() => _pickImage(ImageSource.camera);

  Future<void> _pickImage(ImageSource source) async {
    if (isImageBusy.value) return;
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 92,
      );
      if (picked == null) return;

      isImageBusy.value = true;

      final originalFile = File(picked.path);
      final originalBytes = await originalFile.length();
      if (originalBytes > _maxOriginalBytes) {
        customSnackBar(
          text: 'Image is too large. Please pick a smaller photo.',
          type: SnackBarType.error,
        );
        return;
      }

      final compressed = await _compressImage(originalFile);
      if (compressed == null) {
        customSnackBar(
          text: 'Could not process the selected image.',
          type: SnackBarType.error,
        );
        return;
      }

      if (await compressed.length() > _maxImageBytes) {
        customSnackBar(
          text: 'Image is still over 5 MB after compression.',
          type: SnackBarType.error,
        );
        return;
      }

      pendingLocalImage.value = compressed;
    } catch (_) {
      customSnackBar(text: 'Failed to pick image.', type: SnackBarType.error);
    } finally {
      isImageBusy.value = false;
    }
  }

  Future<File?> _compressImage(File source) async {
    final dir = await getTemporaryDirectory();
    final target =
        '${dir.path}/finance_bill_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final result = await FlutterImageCompress.compressAndGetFile(
      source.absolute.path,
      target,
      minWidth: _compressLongestSide,
      minHeight: _compressLongestSide,
      quality: _compressJpegQuality,
      format: CompressFormat.jpeg,
      keepExif: false,
    );
    return result == null ? null : File(result.path);
  }

  void removeImage() {
    pendingLocalImage.value = null;
    if ((remoteImageUrl.value ?? '').isNotEmpty) {
      _markedRemoteBillForDeletion = true;
    }
    remoteImageUrl.value = null;
  }

  Future<String?> _uploadPendingImage() async {
    final file = pendingLocalImage.value;
    if (file == null) return null;
    return PhotoApi().upload(file, kind: 'bill');
  }

  // nestiy.com keeps the recurring rule in step with the transaction:
  // it starts, updates or stops the rule, fills in any repeats owed
  // since a backdated date, and removes a replaced bill photo.
  Future<void> saveItem() async {
    // Close the keyboard first: the share sheet and the page closing must not
    // leave it open (or hand the focus back to the list's search box).
    FocusManager.instance.primaryFocus?.unfocus();
    if (selectedGroup.value == null) {
      isGroupError.value = true;
    }

    if (!formKey.currentState!.validate() || selectedGroup.value == null) {
      return;
    }

    try {
      isLoading.value = true;

      final group = selectedGroup.value!;
      final note = noteController.text.trim();
      final amount = double.tryParse(amountController.text.trim()) ?? 0;

      final shareNow = sharing;
      if (shareNow) {
        final (_, problem) = share.payload(amount);
        if (problem != null) {
          customSnackBar(text: problem, type: SnackBarType.error);
          return;
        }
      }

      final newPhotoId = await _uploadPendingImage();
      final photoId =
          newPhotoId ?? (_markedRemoteBillForDeletion ? '' : null);

      final existing = _editingItem;
      Map<String, dynamic>? split;
      if (group.shared) {
        final (payload, problem) = _splitPayload();
        if (problem != null) {
          customSnackBar(text: problem, type: SnackBarType.error);
          return;
        }
        split = payload;
      }
      final saved = await _api.saveItem(
        id: existing?.id,
        itemCode: existing?.itemCode ?? itemCode,
        groupId: group.id,
        amount: amount,
        note: note.isEmpty ? null : note,
        date: date.value,
        isRecurring: isRecurring.value,
        recurringFrequency: isRecurring.value ? recurringFrequency.value : null,
        photoId: photoId,
        fromBankEmail: fromBankEmail && existing == null,
        reversed: reversed.value,
        paidBy: group.shared ? paidBy.value : null,
        split: split,
      );

      // Then the link, sent with the phone's share sheet (receipt attached).
      if (shareNow) {
        await share.shareSaved(
          itemId: saved.id,
          amount: amount,
          localReceipt: pendingLocalImage.value,
          receiptUrl: saved.billUrl,
        );
      } else if (!group.shared && share.existing != null) {
        await share.stop(saved.id);
      }

      Get.back(result: true);
      customSnackBar(
        text: existing != null
            ? 'Item updated successfully'
            : 'Item added successfully',
      );

      Get.find<DataChangeService>().notifyDataChanged();
    } on ApiException catch (e) {
      if (e.isLimitReached) {
        showMembershipNotice(e);
      } else {
        customSnackBar(text: e.message, type: SnackBarType.error);
      }
    } catch (_) {
      customSnackBar(
        text: isEditMode
            ? 'Failed to update item. Please try again.'
            : 'Failed to add item. Please try again.',
        type: SnackBarType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }
}
