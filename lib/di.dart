import 'package:get/get.dart';
import 'api/api_client.dart';
import 'modules/auth/services/auth_service.dart';
import 'shared/services/storage_service.dart';
import 'shared/services/theme_service.dart';
import 'shared/services/tips_service.dart';
import 'shared/services/cloud_settings_service.dart';
import 'modules/finance_items/services/carry_forward_service.dart';
import 'shared/services/data_change_service.dart';
import 'shared/services/budget_alert_service.dart';
import 'shared/services/holiday_service.dart';
import 'shared/services/status_service.dart';
import 'modules/bank_mail/services/bank_mail_service.dart';
import 'modules/finance_items/services/quick_labels_service.dart';
import 'modules/shared_groups/services/shared_groups_service.dart';

Future<void> initDependencies() async {
  // Initialize Storage Service
  await Get.putAsync<StorageService>(
    () => StorageService().init(),
    permanent: true,
  );

  // Light / dark theme (needs StorageService)
  Get.put<ThemeService>(ThemeService().init(), permanent: true);
  Get.put<TipsService>(TipsService().init(), permanent: true);
  // Status messages shown by Nestiy in the tip card (customSnackBar)
  Get.put<StatusService>(StatusService(), permanent: true);

  // nestiy.com API and the signed-in account (restored from the phone's keychain)
  final api = Get.put<ApiClient>(ApiClient(), permanent: true);
  final auth = Get.put<AuthService>(AuthService(api), permanent: true);
  await auth.restore();

  // Public holidays for the date picker (loaded when the picker opens)
  Get.put<HolidayService>(HolidayService(), permanent: true);

  // Initialize Data Change Service
  Get.put<DataChangeService>(DataChangeService(), permanent: true);

  // Settings kept with the account on nestiy.com, so every phone has them
  // (before BankMailService: it keeps the inbox's password there too).
  final cloud = Get.put<CloudSettingsService>(CloudSettingsService().init(), permanent: true);

  // The quick labels above a transaction's info (the user's own, saved with the account).
  Get.put<QuickLabelsService>(QuickLabelsService().init(), permanent: true);

  // Carry forward: last cycle's budget balance into this cycle (kept with the account).
  final carry = Get.put<CarryForwardService>(CarryForwardService().init(), permanent: true);

  // Over-budget notifications (needs the API and the signed-in account)
  await Get.putAsync<BudgetAlertService>(
    () => BudgetAlertService().init(),
    permanent: true,
  );

  // Bank alert emails → Automatic Transactions (needs BudgetAlertService
  // for its notifications)
  final bankMail = await Get.putAsync<BankMailService>(
    () => BankMailService().init(),
    permanent: true,
  );
  if (auth.user.value != null) {
    // The account's settings first (a new phone gets its bank email alerts), then the inbox.
    cloud.sync().whenComplete(() {
      bankMail.check();
      carry.runAutoAll();
    });
  }

  // Shared groups: invitation links, and what the other members added
  // (a notification when the app opens).
  final sharedGroups = await Get.putAsync<SharedGroupsService>(
    () => SharedGroupsService().init(),
    permanent: true,
  );
  if (auth.user.value != null) sharedGroups.checkActivity();
}
