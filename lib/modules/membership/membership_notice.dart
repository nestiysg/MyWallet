import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../api/api_client.dart';
import '../../shared/widgets/custom_button.dart';
import '../../shared/widgets/nestiy.dart';
import '../../theme/app_theme.dart';

/// Shown only when nestiy.com refuses a save because the account reached one
/// of its limits (`code: plan_limit`). Nestiy says which limit was reached,
/// and a plain-text line "Manage your account at nestiy.com" (owner, Dec 2026)
/// so people know where to look. The app never sells anything, names plans or
/// prices, or links anywhere to buy (App Review 3.1.1 / 3.1.3): the line is not
/// tappable and has no buy words. The server's own message (which does) is not shown.
Future<void> showMembershipNotice(ApiException e) {
  final (title, message) = membershipNoticeText(e.data?['limit']);
  return Get.bottomSheet(
    // Runs to the bottom edge (no gap showing the screen behind), glass rim on top.
    Container(
        padding: EdgeInsets.fromLTRB(24, 20, 24, 20 + MediaQuery.paddingOf(Get.context!).bottom),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: GlassRim(dark: AppTheme.isDark),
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
            const SizedBox(height: 10),
            Text(
              membershipNoticeAccountLine,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textColor, height: 1.4),
            ),
            const SizedBox(height: 20),
            CustomButton(label: 'OK', onPressed: () => Get.back()),
          ],
        ),
      ),
    isScrollControlled: true,
  );
}

/// Plain text, never a link (App Review 3.1.1 / 3.1.3).
const membershipNoticeAccountLine = 'Manage your account at nestiy.com';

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
