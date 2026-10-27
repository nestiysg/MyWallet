import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../theme/theme.dart';
import '../constants/app_constants.dart';
import '../services/status_service.dart';

enum SnackBarType { success, error, info }

/// Tells the person how something went. Where the screen has a "Tip from
/// Nestiy" card, Nestiy says it there for a moment; elsewhere it's a banner
/// at the bottom, clear of the screen's title.
customSnackBar({
  required String text,
  SnackBarType type = SnackBarType.success,
}) {
  if (Get.isRegistered<StatusService>()) {
    final status = Get.find<StatusService>();
    if (status.hasHostOn(Get.currentRoute)) {
      if (Get.isSnackbarOpen) Get.closeAllSnackbars();
      status.show(text, type);
      return null;
    }
  }
  if (Get.isSnackbarOpen) {
    Get.closeAllSnackbars();
  }
  return Get.rawSnackbar(
    message: text,
    backgroundColor: SnackBarType.success == type
        ? AppTheme.primaryColor.withValues(alpha: 0.8)
        : SnackBarType.error == type
        ? AppTheme.errorColor.withValues(alpha: 0.8)
        : AppTheme.infoColor.withValues(alpha: 0.9),
    messageText: Text(
      text,
      style: ThemeData().textTheme.bodyMedium?.copyWith(color: Colors.white),
    ),
    snackPosition: SnackPosition.BOTTOM,
    margin: EdgeInsets.fromLTRB(AppConstants.defaultPadding, 0, AppConstants.defaultPadding, 96),
    borderRadius: AppConstants.defaultBorderRadius,
  );
}
