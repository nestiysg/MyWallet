import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../routes/app_routes.dart';
import '../../../theme/app_theme.dart';
import '../controllers/finance_controller.dart';
import '../models/finance_category.dart';
import '../models/finance_group_model.dart';
import '../models/finance_group_summary.dart';

String _money(double amount, String currency) =>
    '$currency ${NumberFormat('#,##0.00').format(amount)}';

// Budget/limit figures show as whole numbers — only actual spend keeps
// decimals.
String _moneyWhole(double amount, String currency) =>
    '$currency ${NumberFormat('#,##0').format(amount)}';

/// "Groups" section — a card per finance group with a spend-vs-limit
/// badge and progress bar for the currently-selected period. Cards can
/// be long-pressed and dragged to reorder them.
class FinanceGroupsSection extends StatelessWidget {
  const FinanceGroupsSection({
    super.key,
    required this.summaries,
    required this.onDeleteGroup,
    this.onLeaveGroup,
    required this.onReorder,
    this.closedCount = 0,
    this.showClosed = false,
    this.onToggleShowClosed,
  });

  final List<FinanceGroupSummary> summaries;
  final Future<void> Function(FinanceGroupModel group) onDeleteGroup;

  /// Someone else's shared group: swiping leaves it instead of deleting.
  final Future<bool> Function(FinanceGroupModel group)? onLeaveGroup;
  final void Function(int oldIndex, int newIndex) onReorder;

  /// How many of this tab's groups are closed (the "Show closed" switch
  /// appears when there are any), whether they're shown, and the switch.
  final int closedCount;
  final bool showClosed;
  final VoidCallback? onToggleShowClosed;

  Future<bool> _confirmDeleteGroup(
    BuildContext context,
    FinanceGroupModel group,
  ) async {
    if (group.shared && !group.isOwner) return _confirmLeaveGroup(context, group);
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        title: const Text('Delete Group'),
        content: Text(
          group.shared
              ? 'Are you sure you want to delete "${group.name}"? It will be deleted for everyone in it, with all its transactions. This cannot be undone.'
              : 'Are you sure you want to delete "${group.name}"? All transactions in this group will also be permanently deleted. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (result == true) {
      await onDeleteGroup(group);
      return true;
    }
    return false;
  }

  Future<bool> _confirmLeaveGroup(BuildContext context, FinanceGroupModel group) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Group'),
        content: Text('Leave "${group.name}"? It will no longer be in your groups. Settle up before you leave.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (result != true || onLeaveGroup == null) return false;
    return onLeaveGroup!(group);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Groups',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textColor,
                  ),
                ),
              ),
              if (closedCount > 0)
                _ShowClosedToggle(
                  count: closedCount,
                  shown: showClosed,
                  onTap: onToggleShowClosed,
                )
              else if (summaries.length > 1)
                Text(
                  'Hold & drag to reorder',
                  style: TextStyle(fontSize: 12, color: AppTheme.greyColor),
                ),
            ],
          ),
        ),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: summaries.length,
          // onReorderItem replaces this only from Flutter 3.41; keep
          // onReorder so older SDKs allowed by pubspec still build.
          // ignore: deprecated_member_use
          onReorder: onReorder,
          // Lift the dragged card with a slight scale instead of the
          // default rectangular elevation, which would also shade the
          // card's bottom margin.
          proxyDecorator: (child, index, animation) => AnimatedBuilder(
            animation: animation,
            builder: (context, child) => Transform.scale(
              scale: 1 + 0.03 * Curves.easeOut.transform(animation.value),
              child: child,
            ),
            child: Material(type: MaterialType.transparency, child: child),
          ),
          itemBuilder: (context, index) {
            final summary = summaries[index];
            return Dismissible(
              key: ValueKey(summary.group.id),
              direction: DismissDirection.endToStart,
              confirmDismiss: (_) =>
                  _confirmDeleteGroup(context, summary.group),
              background: Container(
                margin: const EdgeInsets.only(bottom: 12),
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.delete,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              child: _GroupCard(summary: summary),
            );
          },
        ),
      ],
    );
  }
}

const _tileHeight = 96.0;
const _tilePadding = 12.0;

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.summary});

  final FinanceGroupSummary summary;

  @override
  Widget build(BuildContext context) {
    final currency = summary.group.currency;
    final isIncome = summary.group.type == FinanceGroupType.income;
    final controller = Get.find<FinanceController>();
    // Folds in upcoming recurring + future-dated amounts for the rest
    // of the period, not just what's already posted. Income shows it
    // as its total; for expenses, heading over the budget with what's
    // coming is a warning sign.
    final projectedSpent = controller.projectedSpent(summary);
    // The red alarm for a real budget gone over, counting what's still
    // to come this period; a warning sign for a virtual budget (a monthly
    // budget's share of this week) gone over or 90% of a real one used
    // (see FinanceGroupSummary).
    final over = summary.isOverBudget;
    final warning = summary.needsWarning;
    final category = FinanceCategory.fromId(summary.group.iconId);
    final badgeColor = over
        ? AppTheme.accentColor
        : warning
        ? AppTheme.warningAccentStrong
        : AppTheme.greenText;
    final badgeBg = over
        ? AppTheme.accentColor.withValues(alpha: 0.1)
        : warning
        ? AppTheme.warningAccentStrong.withValues(alpha: 0.12)
        : AppTheme.primaryColor.withValues(alpha: 0.12);
    // Income groups always show a total, never "Remaining" / "Over
    // budget" — those only make sense against an expense budget.
    final badgeLabel = isIncome
        ? '${_money(projectedSpent, currency)} Total'
        : summary.hasBudget
        ? '${_moneyWhole(summary.diff, currency)} '
              '${over ? 'Over budget' : summary.isOver ? 'Over' : 'Remaining'}'
        : _money(projectedSpent, currency);
    final progress = isIncome
        ? (summary.hasLimit
              ? (projectedSpent / summary.scaledLimit).clamp(0, 1).toDouble()
              : 1.0)
        : summary.progress;
    final closed = summary.group.closed;
    final barColor = over
        ? AppTheme.accentColor
        : warning
        ? AppTheme.warningAccentStrong
        : AppTheme.primaryColor;

    // Every tile is the same height: the group's picture fills it top to
    // bottom (with the same space above and below), and the name stays on
    // one line.
    final card = GestureDetector(
      onTap: () => Get.toNamed(
        Routes.financeItems(summary.group.id, summary.group.name),
      ),
      child: Container(
        key: ValueKey('group-tile-${summary.group.id}'),
        height: _tileHeight,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(_tilePadding),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.all(10),
                child: category != null
                    ? SvgPicture.asset(category.assetPath, fit: BoxFit.contain)
                    : FittedBox(
                        child: Icon(
                          Icons.account_balance_wallet_outlined,
                          color: AppTheme.primaryColor,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      if (summary.group.shared) ...[
                        Icon(Icons.group_rounded, size: 16, color: AppTheme.primaryColor),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Text(
                          summary.group.name,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textColor,
                          ),
                        ),
                      ),
                      if (warning) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.warning_amber_rounded,
                          color: AppTheme.warningAccentStrong,
                          size: 18,
                        ),
                      ],
                      _CloseButton(
                        closed: closed,
                        onTap: () => controller.setGroupClosed(summary.group, !closed),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            badgeLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: badgeColor,
                            ),
                          ),
                        ),
                      ),
                      if (summary.carriedOut != null) ...[
                        const SizedBox(width: 8),
                        Icon(Icons.redo_rounded, size: 14, color: AppTheme.greyColor),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            'Carried to ${summary.carriedTo}',
                            key: ValueKey('carried-out-${summary.group.id}'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.greyColor),
                          ),
                        ),
                      ],
                      if (summary.group.shared && summary.myShare != null) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Your share ${_money(summary.myShare!, currency)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.greyColor),
                          ),
                        ),
                      ],
                    ],
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      backgroundColor: AppTheme.backgroundColor,
                      valueColor: AlwaysStoppedAnimation(barColor),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    // A closed group is greyed out; its buttons still work.
    return closed
        ? ColorFiltered(
            colorFilter: const ColorFilter.matrix(<double>[
              0.2126, 0.7152, 0.0722, 0, 0,
              0.2126, 0.7152, 0.0722, 0, 0,
              0.2126, 0.7152, 0.0722, 0, 0,
              0, 0, 0, 0.55, 0,
            ]),
            child: card,
          )
        : card;
  }
}

/// Closes a group, or opens a closed one again.
class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.closed, required this.onTap});

  final bool closed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: closed ? 'Open group' : 'Close group',
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 28),
      padding: EdgeInsets.zero,
      onPressed: onTap,
      icon: Icon(
        closed ? Icons.lock_rounded : Icons.lock_open_rounded,
        size: 20,
        color: closed ? AppTheme.greyColor : AppTheme.greyTint1,
      ),
    );
  }
}

/// "Closed (2)" switch above the groups: shows or hides closed groups.
class _ShowClosedToggle extends StatelessWidget {
  const _ShowClosedToggle({required this.count, required this.shown, this.onTap});

  final int count;
  final bool shown;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: shown,
      child: InkWell(
        key: const ValueKey('show-closed'),
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: shown ? AppTheme.primaryColor.withValues(alpha: 0.14) : AppTheme.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: shown ? AppTheme.primaryColor : AppTheme.dividerColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                shown ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                size: 16,
                color: shown ? AppTheme.primaryColor : AppTheme.greyColor,
              ),
              const SizedBox(width: 6),
              Text(
                '${shown ? 'Hide' : 'Show'} closed ($count)',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: shown ? AppTheme.primaryColor : AppTheme.greyColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Loading placeholder for [FinanceGroupsSection].
class FinanceGroupsSectionShimmer extends StatelessWidget {
  const FinanceGroupsSectionShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              _ShimmerBox(width: 90, height: 20, radius: 6),
              _ShimmerBox(width: 52, height: 14, radius: 6),
            ],
          ),
        ),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: 3,
          itemBuilder: (context, index) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _ShimmerBox(width: 120, height: 16),
                            SizedBox(height: 6),
                            _ShimmerBox(width: 70, height: 12),
                          ],
                        ),
                      ),
                      _ShimmerBox(width: 80, height: 22, radius: 999),
                    ],
                  ),
                  SizedBox(height: 12),
                  _ShimmerBox(width: double.infinity, height: 6, radius: 999),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _ShimmerBox extends StatefulWidget {
  const _ShimmerBox({
    required this.width,
    required this.height,
    this.radius = 8,
  });

  final double width;
  final double height;
  final double radius;

  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final start = -1.0 + (_controller.value * 2.0);
        final end = start + 1.0;

        return ShaderMask(
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(start, 0),
            end: Alignment(end, 0),
            colors: [
              AppTheme.dividerColor,
              AppTheme.greyTint2,
              AppTheme.dividerColor,
            ],
            stops: const [0.1, 0.45, 0.9],
          ).createShader(bounds),
          blendMode: BlendMode.srcATop,
          child: Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              color: AppTheme.dividerColor,
              borderRadius: BorderRadius.circular(widget.radius),
            ),
          ),
        );
      },
    );
  }
}
