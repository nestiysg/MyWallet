import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../api/api_client.dart';
import '../../../routes/app_routes.dart';
import '../../../shared/widgets/custom_button.dart';
import '../../../shared/widgets/nestiy.dart';
import '../../../theme/app_theme.dart';
import '../services/pro_service.dart';

/// Shown when nestiy.com refuses a save because the free plan's limit was
/// reached (`code: plan_limit`): Nestiy explains, with the way to Pro.
Future<void> showPlanLimit(ApiException e) {
  final title = switch (e.data?['limit']) {
    'wallet_per_day' => 'That’s today’s transactions',
    'wallet_auto' => 'That’s this month’s automatic transactions',
    'wallet_recurring' => 'That’s your recurring transaction',
    _ => 'You’ve reached your plan’s limit',
  };
  final canBuy = inAppPurchaseAvailable;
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
              e.message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppTheme.greyColor, height: 1.4),
            ),
            const SizedBox(height: 20),
            if (canBuy) ...[
              CustomButton(
                label: 'See Nestiy Pro',
                prefixIcon: const Icon(Icons.workspace_premium_rounded),
                onPressed: () {
                  Get.back();
                  Get.toNamed(Routes.PRO);
                },
              ),
              const SizedBox(height: 8),
            ],
            CustomButton(
              label: canBuy ? 'Not now' : 'OK',
              variant: canBuy ? ButtonVariant.text : ButtonVariant.primary,
              onPressed: () => Get.back(),
            ),
          ],
        ),
      ),
    ),
    isScrollControlled: true,
  );
}
