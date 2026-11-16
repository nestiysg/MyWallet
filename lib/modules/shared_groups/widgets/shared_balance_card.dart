import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../theme/app_theme.dart';
import '../../../shared/widgets/custom_button.dart';
import '../models/shared_models.dart';

/// On a shared group's page: where this user stands, everyone's balance,
/// and the way to settle up, see the members or invite someone.
class SharedBalanceCard extends StatelessWidget {
  const SharedBalanceCard({
    super.key,
    required this.details,
    required this.myId,
    required this.onSettleUp,
    required this.onMembers,
  });

  final SharedGroupDetails details;
  final int myId;
  final VoidCallback onSettleUp;
  final VoidCallback onMembers;

  @override
  Widget build(BuildContext context) {
    final currency = details.group.currency;
    final money = NumberFormat('#,##0.00');
    final me = details.person(myId);
    final myNet = me?.net ?? 0;
    final settled = details.settleUp.isEmpty;
    final headline = myNet.abs() < 0.005
        ? (settled ? 'Everyone is settled up' : 'You’re settled up')
        : myNet > 0
        ? 'You are owed $currency ${money.format(myNet)}'
        : 'You owe $currency ${money.format(-myNet)}';
    final headColor = myNet.abs() < 0.005
        ? AppTheme.primaryColor
        : myNet > 0
        ? AppTheme.incomeColor
        : AppTheme.accentColor;
    // Who pays whom, as the fewest payments.
    final lines = [
      for (final s in details.settleUp)
        '${s.from == myId ? 'You' : details.nameOf(s.from)} '
            '${s.from == myId ? 'pay' : 'pays'} '
            '${s.to == myId ? 'you' : details.nameOf(s.to)} $currency ${money.format(s.amount)}',
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.dividerColor.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.group_rounded, color: AppTheme.primaryColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  headline,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: headColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Each person: paid, their portion, and their balance.
          for (final p in details.people.where((p) => p.isMember || p.net.abs() >= 0.005))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${p.id == myId ? 'You' : p.name}${p.isMember ? '' : ' (left)'}',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppTheme.textColor),
                        ),
                        Text(
                          '${details.group.type.name == 'income' ? 'Got' : 'Paid'} ${money.format(p.paid)} · Share ${money.format(p.share)}',
                          style: TextStyle(fontSize: 12, color: AppTheme.greyColor),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 84,
                    child: Text(
                      p.net.abs() < 0.005 ? 'settled' : '${p.net > 0 ? '+' : '-'}${money.format(p.net.abs())}',
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: p.net.abs() < 0.005
                            ? AppTheme.greyColor
                            : p.net > 0
                            ? AppTheme.incomeColor
                            : AppTheme.accentColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (lines.isNotEmpty) ...[
            Divider(height: 18, color: AppTheme.dividerColor),
            for (final l in lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Icon(Icons.arrow_forward_rounded, size: 15, color: AppTheme.greyColor),
                    const SizedBox(width: 6),
                    Expanded(child: Text(l, style: TextStyle(fontSize: 13, color: AppTheme.textColor))),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: CustomButton(
                  key: const ValueKey('members-button'),
                  label: 'Members (${details.group.members.length})',
                  height: 42,
                  variant: ButtonVariant.secondary,
                  textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  prefixIcon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                  onPressed: onMembers,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: CustomButton(
                  key: const ValueKey('settle-button'),
                  label: 'Settle up',
                  height: 42,
                  textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  prefixIcon: const Icon(Icons.handshake_rounded, size: 18),
                  onPressed: onSettleUp,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
