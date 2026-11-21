import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../api/api_client.dart';
import '../../api/item_share_api.dart';
import '../../routes/app_routes.dart';
import '../../shared/services/data_change_service.dart';
import '../../shared/widgets/custom_snackbar.dart';
import '../../shared/widgets/nestiy.dart';
import '../../theme/app_theme.dart';

/// "Owe" (Expenses tab): what this user owes others, from shared groups.
/// "Owed" (Income tab): what others owe this user, from shared groups and
/// transactions shared by link; money that will come in. Each person with
/// their amount, and the total per currency.
class OwedSheet extends StatefulWidget {
  const OwedSheet({super.key, required this.owe});

  /// true: what I owe; false: what I'm owed.
  final bool owe;

  static Future<void> show({required bool owe}) =>
      Get.bottomSheet<void>(OwedSheet(owe: owe), isScrollControlled: true);

  @override
  State<OwedSheet> createState() => _OwedSheetState();
}

class _OwedSheetState extends State<OwedSheet> {
  List<OwedEntry>? _entries;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final (owe, owed) = await OwedApi().load();
      if (mounted) setState(() => _entries = widget.owe ? owe : owed);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.isNotFound ? 'Update nestiy.com to see this.' : e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Couldn’t load this. Check your connection and try again.');
    }
  }

  Future<void> _markPaid(OwedEntry e) async {
    try {
      await OwedApi().setPaid(e.itemId!, e.name, true);
      customSnackBar(text: '${e.name} has paid.');
      Get.find<DataChangeService>().notifyDataChanged();
      await _load();
    } on ApiException catch (err) {
      customSnackBar(text: err.message, type: SnackBarType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat('#,##0.00');
    final entries = _entries;
    final totals = <String, double>{};
    for (final e in entries ?? const <OwedEntry>[]) {
      totals[e.currency] = (totals[e.currency] ?? 0) + e.amount;
    }
    final color = widget.owe ? AppTheme.accentColor : AppTheme.incomeColor;

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.owe ? 'You owe' : 'Owed to you',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.textColor),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.owe
                      ? 'What you owe the people in your shared groups. Settle up in the group.'
                      : 'What others owe you, from shared groups and expenses you shared. It comes in when they pay.',
                  style: TextStyle(fontSize: 13, color: AppTheme.greyColor),
                ),
                const SizedBox(height: 12),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: NestiyMessage(pose: NestiyPose.oops, title: 'Oops', message: _error, size: 90),
                  )
                else if (entries == null)
                  const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
                else if (entries.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: NestiyMessage(
                      pose: NestiyPose.celebrate,
                      title: widget.owe ? 'You don’t owe anyone' : 'No one owes you',
                      size: 100,
                    ),
                  )
                else ...[
                  Container(
                    key: const ValueKey('owed-total'),
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total', style: TextStyle(fontSize: 13, color: AppTheme.greyColor)),
                        for (final t in totals.entries)
                          Text(
                            '${t.key} ${money.format(t.value)}',
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: entries.length,
                      separatorBuilder: (_, _) => Divider(height: 1, color: AppTheme.dividerColor),
                      itemBuilder: (context, i) {
                        final e = entries[i];
                        final where = e.fromGroup
                            ? 'Shared group · ${e.groupName ?? ''}'
                            : [
                                if ((e.note ?? '').isNotEmpty) e.note!,
                                if (e.date != null) DateFormat('d MMM').format(e.date!),
                              ].join(' · ');
                        return ListTile(
                          key: ValueKey('owed-$i'),
                          contentPadding: EdgeInsets.zero,
                          onTap: e.fromGroup && e.groupId != null
                              ? () {
                                  Get.back();
                                  Get.toNamed(Routes.financeItems(e.groupId!, e.groupName ?? ''));
                                }
                              : null,
                          leading: CircleAvatar(
                            backgroundColor: color.withValues(alpha: 0.14),
                            child: Text(
                              e.name.isEmpty ? '?' : e.name.characters.first.toUpperCase(),
                              style: TextStyle(fontWeight: FontWeight.w800, color: color),
                            ),
                          ),
                          title: Text(e.name, style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textColor)),
                          subtitle: Text(where, maxLines: 1, overflow: TextOverflow.ellipsis),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${e.currency} ${money.format(e.amount)}',
                                style: TextStyle(fontWeight: FontWeight.w800, color: color),
                              ),
                              if (!widget.owe && !e.fromGroup && e.itemId != null)
                                TextButton(
                                  key: ValueKey('owed-paid-$i'),
                                  onPressed: () => _markPaid(e),
                                  child: const Text('Paid'),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
