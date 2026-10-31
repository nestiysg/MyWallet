import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../api/api_client.dart';
import '../../shared/widgets/custom_button.dart';
import '../../shared/widgets/nestiy.dart';
import '../../theme/app_theme.dart';

/// Shown only when nestiy.com refuses a save because the account reached one
/// of its limits (`code: plan_limit`). Nestiy says which limit and asks the
/// person to check their Nestiy membership on nestiy.com. The app never sells
/// anything or names plans or prices, and the server's own message (which
/// does) is not shown.
Future<void> showMembershipNotice(ApiException e) {
  final (title, message) = membershipNoticeText(e.data?['limit']);
  return Get.bottomSheet(
    SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const NestiyImage(NestiyPose.thinking, size: 110),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppTheme.textColor),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppTheme.greyColor, height: 1.4),
            ),
            const SizedBox(height: 12),
            Text(
              kMembershipLine,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textColor, height: 1.4),
            ),
            const SizedBox(height: 20),
            CustomButton(label: 'OK', onPressed: () => Get.back()),
          ],
        ),
      ),
    ),
    isScrollControlled: true,
  );
}

/// The line that points to nestiy.com (plain text, no link or button).
const kMembershipLine = 'Please check your Nestiy membership at nestiy.com.';

/// The notice's title and message for a limit nestiy.com reports.
(String, String) membershipNoticeText(Object? limit) => switch (limit) {
  'wallet_per_day' => (
    'That’s all for today',
    'Your account has reached today’s limit for new transactions.',
  ),
  'wallet_auto' => (
    'Automatic transactions are full',
    'Your account has reached this month’s limit for transactions from bank emails. '
        'You can still add this one by hand.',
  ),
  'wallet_recurring' => (
    'Recurring transactions are full',
    'Your account has reached its limit for recurring transactions of this kind. '
        'You can stop one you no longer need in your recurring list.',
  ),
  _ => ('Your account has reached its limit', 'This can’t be added right now.'),
};
