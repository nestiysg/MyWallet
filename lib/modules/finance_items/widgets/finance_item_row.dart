import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../api/photo_api.dart';
import '../../../theme/app_theme.dart';
import '../../finance/models/finance_category.dart';
import '../../finance/models/finance_group_model.dart';
import '../models/finance_item_model.dart';
import '../models/money_direction.dart';
import '../services/quick_labels_service.dart';

String _money(double amount, String currency) =>
    '$currency ${NumberFormat('#,##0.00').format(amount)}';

/// A single finance transaction row: icon, name/note, amount, date,
/// recurring pill, and an Edit tap target.
class FinanceItemRow extends StatelessWidget {
  const FinanceItemRow({super.key, required this.item, required this.onTap, this.detail, this.onShare});

  final FinanceItemModel item;
  final VoidCallback onTap;

  /// A shared group's line under the date: who paid and this user's share.
  final String? detail;

  /// Share this transaction with others (outside shared groups).
  final VoidCallback? onShare;

  static final _dateFormat = DateFormat('d MMM yyyy');

  static const _scheduleLabels = {
    BudgetResetFrequency.daily: 'Daily',
    BudgetResetFrequency.weekly: 'Weekly',
    BudgetResetFrequency.monthly: 'Monthly',
    BudgetResetFrequency.yearly: 'Yearly',
  };

  /// The picture of the quick label the note starts with ("Baby · milk" → Baby's icon).
  String? get _labelIcon {
    if (!Get.isRegistered<QuickLabelsService>()) return null;
    final label = Get.find<QuickLabelsService>().labelOf(item.note, item.type);
    return label == null ? null : FinanceCategory.fromId(label.icon)?.assetPath;
  }

  @override
  Widget build(BuildContext context) {
    final moneyIn = isMoneyIn(item.type, item.amount);
    // Softer than the day's total above the row, which stands out instead.
    final amountColor = item.isSettlement
        ? AppTheme.greyColor
        : (moneyIn ? AppTheme.incomeColor : AppTheme.accentColor).withValues(alpha: 0.7);
    final amountText = item.isSettlement
        ? _money(item.amount.abs(), item.currency)
        : '${moneyIn ? '+' : '-'} ${_money(item.amount.abs(), item.currency)}';
    final title = (item.note ?? '').trim().isNotEmpty
        ? item.note!.trim()
        : (item.groupName.isNotEmpty ? item.groupName : 'Transaction');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Thumbnail(billUrl: item.billUrl, labelIcon: _labelIcon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      amountText,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: amountColor,
                      ),
                    ),
                  ],
                ),
                if (detail != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    detail!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.greyColor),
                  ),
                ],
                const SizedBox(height: 5),
                Row(
                  children: [
                    Text(
                      _dateFormat.format(item.date),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.greyColor,
                      ),
                    ),
                    if (item.isRecurring &&
                        item.recurringFrequency != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.autorenew_rounded,
                              size: 10,
                              color: AppTheme.greenText,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _scheduleLabels[item.recurringFrequency] ?? '',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.greenText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const Spacer(),
                    if (onShare != null) ...[
                      GestureDetector(
                        key: ValueKey('share-item-${item.id}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: onShare,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.ios_share_rounded, size: 12, color: AppTheme.greenText),
                            const SizedBox(width: 4),
                            Text(
                              'Share',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.greenText),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                    ],
                    GestureDetector(
                      onTap: onTap,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.edit_outlined,
                            size: 12,
                            color: AppTheme.greyTint1,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Edit',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.greyTint1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bill photo thumbnail, falling back to a receipt icon when no
/// bill was attached (or it fails to load).
class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.billUrl, this.labelIcon});

  final String? billUrl;

  /// The quick label's picture, shown when there's no bill photo.
  final String? labelIcon;

  static const double _size = 52;

  @override
  Widget build(BuildContext context) {
    final hasBill = (billUrl ?? '').isNotEmpty;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: _size,
        height: _size,
        decoration: AppTheme.glassInset(radius: 12),
        child: hasBill
            ? Image.network(
                billUrl!,
                fit: BoxFit.cover,
                headers: PhotoApi.headers,
                loadingBuilder: (_, child, progress) {
                  if (progress == null) return child;
                  return Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  );
                },
                errorBuilder: (_, __, ___) => _placeholder(),
              )
            : _placeholder(),
      ),
    );
  }

  Widget _placeholder() {
    if (labelIcon case final icon?) {
      return Padding(
        padding: const EdgeInsets.all(10),
        child: SvgPicture.asset(icon, key: const ValueKey('item-label-icon'), fit: BoxFit.contain),
      );
    }
    return Center(
      child: Icon(
        Icons.receipt_long_outlined,
        color: AppTheme.greyTint1,
        size: 22,
      ),
    );
  }
}
