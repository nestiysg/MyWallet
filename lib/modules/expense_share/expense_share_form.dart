import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../api/item_share_api.dart';
import '../../api/photo_api.dart';
import '../../shared/services/storage_service.dart';
import '../../shared/widgets/custom_snackbar.dart';
import '../shared_groups/models/shared_models.dart';
import 'models/item_share.dart';

/// Someone the transaction is shared with: their name, and their percentage
/// or exact amount.
class ShareRow {
  ShareRow([String name = '']) : name = TextEditingController(text: name);

  final TextEditingController name;
  final TextEditingController value = TextEditingController();

  void dispose() {
    name.dispose();
    value.dispose();
  }
}

/// Sharing one transaction (not in a shared group) with other people: who,
/// and how it's split, chosen for this transaction alone. Saving makes a
/// link (website v99) sent with the phone's share sheet, receipt included.
class ExpenseShareForm {
  /// Names used before, offered as one-tap chips (kept with the account).
  static const recentKey = 'share_recent_people';
  static const maxPeople = 20;

  final on = false.obs;
  final mode = SplitMode.equal.obs;
  final includeMe = true.obs;
  final people = <ShareRow>[].obs;
  final myValue = TextEditingController();

  /// Bumped when a value changes, so the "left to split" line updates.
  final tick = 0.obs;

  /// The link this transaction already has (editing).
  ItemShare? existing;

  /// The phone's share sheet opens from here (iOS 26 and iPad need it).
  final buttonKey = GlobalKey();

  ExpenseShareForm() {
    myValue.addListener(_changed);
  }

  void _changed() => tick.value++;

  StorageService? get _storage => Get.isRegistered<StorageService>() ? Get.find<StorageService>() : null;

  List<String> get recentNames {
    final used = people.map((p) => p.name.text.trim().toLowerCase()).toSet();
    return (_storage?.getStringList(recentKey) ?? const <String>[])
        .where((n) => !used.contains(n.toLowerCase()))
        .take(8)
        .toList();
  }

  void toggle(bool value) {
    on.value = value;
    if (value && people.isEmpty) addPerson();
  }

  void addPerson([String name = '']) {
    if (people.length >= maxPeople - 1) return;
    final row = ShareRow(name)
      ..value.addListener(_changed)
      ..name.addListener(_changed);
    people.add(row);
  }

  void removePerson(ShareRow row) {
    people.remove(row);
    row.dispose();
    tick.value++;
  }

  void selectMode(SplitMode m) {
    mode.value = m;
    tick.value++;
  }

  static double _num(TextEditingController c) => double.tryParse(c.text.trim().replaceAll(',', '')) ?? 0;

  /// People splitting equally: the named ones (a blank row isn't anyone yet), and you.
  int get headCount => people.where((p) => p.name.text.trim().isNotEmpty).length + (includeMe.value ? 1 : 0);

  /// What's still to give out: percentage points (by %) or money (exact).
  double remaining(double amount) {
    final given = people.fold(0.0, (t, p) => t + _num(p.value)) + (includeMe.value ? _num(myValue) : 0);
    return switch (mode.value) {
      SplitMode.equal => 0,
      SplitMode.percent => 100 - given,
      SplitMode.exact => amount - given,
    };
  }

  /// A person's portion for the preview.
  double portion(double amount, TextEditingController? value) => switch (mode.value) {
    SplitMode.equal => headCount == 0 ? 0 : amount / headCount,
    SplitMode.percent => amount * _num(value!) / 100,
    SplitMode.exact => _num(value!),
  };

  /// The people to send, or what's wrong.
  (List<Map<String, dynamic>>?, String?) payload(double amount) {
    final named = people.where((p) => p.name.text.trim().isNotEmpty).toList();
    if (named.isEmpty) return (null, 'Add at least one person to share with.');
    if (named.length + (includeMe.value ? 1 : 0) < 2) return (null, 'Add at least one other person.');
    final names = <String>{};
    for (final p in named) {
      if (!names.add(p.name.text.trim().toLowerCase())) return (null, '"${p.name.text.trim()}" is in the list twice.');
    }
    if (mode.value == SplitMode.percent && remaining(amount).abs() > 0.01) {
      return (null, 'The percentages must add up to 100%.');
    }
    if (mode.value == SplitMode.exact && remaining(amount).abs() > 0.005) {
      return (null, 'The amounts must add up to the total.');
    }
    final withValue = mode.value != SplitMode.equal;
    return (
      [
        if (includeMe.value) {'isMe': true, if (withValue) 'value': _num(myValue)},
        for (final p in named) {'name': p.name.text.trim(), if (withValue) 'value': _num(p.value)},
      ],
      null,
    );
  }

  /// Fills in the form from the link the transaction already has.
  void prefill(ItemShare share) {
    existing = share;
    on.value = true;
    mode.value = share.mode;
    for (final p in people) {
      p.dispose();
    }
    people.clear();
    includeMe.value = share.people.any((p) => p.isMe);
    String fmt(double? v) => v == null ? '' : (v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2));
    for (final p in share.people) {
      if (p.isMe) {
        myValue.text = fmt(p.value);
      } else {
        addPerson(p.name);
        people.last.value.text = fmt(p.value);
      }
    }
    tick.value++;
  }

  Future<void> _rememberNames() async {
    final storage = _storage;
    if (storage == null) return;
    final names = [
      ...people.map((p) => p.name.text.trim()).where((n) => n.isNotEmpty),
      ...(storage.getStringList(recentKey) ?? const <String>[]),
    ];
    final seen = <String>{};
    await storage.setStringList(recentKey, [
      for (final n in names)
        if (seen.add(n.toLowerCase())) n,
    ].take(20).toList());
  }

  /// After the transaction is saved: makes the link and opens the share sheet
  /// with the message and the receipt. False when the link couldn't be made.
  Future<bool> shareSaved({
    required String itemId,
    required double amount,
    File? localReceipt,
    String? receiptUrl,
  }) async {
    final (people, problem) = payload(amount);
    if (problem != null) {
      customSnackBar(text: problem, type: SnackBarType.error);
      return false;
    }
    final share = await ItemShareApi().share(itemId, mode.value, people!);
    existing = share;
    await _rememberNames();
    final receipt = localReceipt ?? await _download(receiptUrl);
    final box = buttonKey.currentContext?.findRenderObject() as RenderBox?;
    final origin = box != null && box.attached && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null;
    try {
      await SharePlus.instance.share(ShareParams(
        text: share.message,
        subject: 'A shared expense on My Wallet',
        files: receipt == null ? null : [XFile(receipt.path)],
        sharePositionOrigin: origin,
      ));
    } catch (_) {
      // No share sheet: the message with its link is copied instead.
      await Clipboard.setData(ClipboardData(text: share.message));
      customSnackBar(text: 'Link copied. Paste it in WhatsApp, SMS or any chat.');
    }
    return true;
  }

  /// The bill photo, saved to a temporary file to go with the message.
  static Future<File?> _download(String? url) async {
    if (url == null || url.isEmpty) return null;
    try {
      final r = await http.get(Uri.parse(url), headers: PhotoApi.headers).timeout(const Duration(seconds: 20));
      if (r.statusCode != 200 || r.bodyBytes.isEmpty) return null;
      final type = r.headers['content-type'] ?? '';
      final ext = type.contains('png') ? 'png' : type.contains('webp') ? 'webp' : 'jpg';
      final file = File('${(await getTemporaryDirectory()).path}/receipt.$ext');
      await file.writeAsBytes(r.bodyBytes, flush: true);
      return file;
    } catch (_) {
      return null;
    }
  }

  /// Stops the link (sharing turned off while editing).
  Future<void> stop(String itemId) async {
    if (existing == null) return;
    await ItemShareApi().stop(itemId);
    existing = null;
  }

  void dispose() {
    for (final p in people) {
      p.dispose();
    }
    myValue.dispose();
  }
}
