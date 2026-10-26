import 'package:get/get.dart';

import '../modules/auth/bindings/auth_binding.dart';
import '../modules/auth/pages/forgot_password_page.dart';
import '../modules/auth/pages/login_page.dart';
import '../modules/auth/pages/register_page.dart';
import '../modules/bank_mail/pages/auto_transactions_page.dart';
import '../modules/bank_mail/pages/bank_mail_settings_page.dart';
import '../modules/dashboard/pages/dashboard_page.dart';
import '../modules/finance/bindings/create_finance_group_binding.dart';
import '../modules/finance/pages/create_finance_group_page.dart';
import '../modules/finance/pages/recurring_rules_page.dart';
import '../modules/finance_items/bindings/add_finance_item_binding.dart';
import '../modules/finance_items/bindings/finance_items_binding.dart';
import '../modules/finance_items/pages/add_finance_item_page.dart';
import '../modules/finance_items/pages/finance_items_list_page.dart';
import '../modules/home/bindings/home_binding.dart';
import '../modules/home/home_page.dart';
import '../modules/onboarding/onboarding_page.dart';
import '../modules/profile_settings/bindings/profile_settings_binding.dart';
import '../modules/profile_settings/pages/profile_settings_page.dart';
import '../modules/delete_account/bindings/delete_account_binding.dart';
import '../modules/delete_account/pages/delete_account_page.dart';
import '../modules/settings/bindings/settings_binding.dart';
import '../modules/settings/pages/settings_page.dart';
import '../modules/web_page/bindings/web_page_binding.dart';
import '../modules/web_page/pages/web_page.dart';
import '../modules/pro/pages/pro_page.dart';
import 'app_routes.dart';
import 'middleware/auth_middleware.dart';

abstract class AppPages {
  static const initial = Routes.HOME;

  static final routes = [
    // ── Public ────────────────────────────────────────────────
    GetPage(
      name: Routes.LOGIN,
      page: () => const LoginPage(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: Routes.ONBOARDING,
      page: () => const OnboardingPage(),
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: Routes.REGISTER,
      page: () => const RegisterPage(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: Routes.FORGOT_PASSWORD,
      page: () => const ForgotPasswordPage(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: Routes.WEB_PAGE,
      page: () => const WebPage(),
      binding: WebPageBinding(),
    ),

    // ── Protected ─────────────────────────────────────────────
    GetPage(
      name: Routes.HOME,
      page: () => const HomePage(),
      binding: HomeBinding(),
      middlewares: [AuthMiddleware()],
      children: [
        GetPage(
          name: Paths.DASHBOARD,
          page: () => const DashboardPage(),
        ),
        GetPage(
          name: Paths.CREATE_FINANCE_GROUP,
          page: () => const CreateFinanceGroupPage(),
          binding: CreateFinanceGroupBinding(),
        ),
        GetPage(
          name: Paths.ADD_FINANCE_ITEM,
          page: () => const AddFinanceItemPage(),
          binding: AddFinanceItemBinding(),
        ),
        GetPage(
          name: '/finance-items/:groupId/:groupName',
          page: () => const FinanceItemsListPage(),
          binding: FinanceItemsBinding(),
        ),
        GetPage(
          name: Paths.SETTINGS,
          page: () => const SettingsPage(),
          binding: SettingsBinding(),
        ),
        GetPage(
          name: Paths.DELETE_ACCOUNT,
          page: () => const DeleteAccountPage(),
          binding: DeleteAccountBinding(),
        ),
        GetPage(
          name: Paths.PROFILE,
          page: () => const ProfileSettingsPage(),
          binding: ProfileSettingsBinding(),
        ),
        GetPage(
          name: Paths.RECURRING_RULES,
          page: () => const RecurringRulesPage(),
        ),
        GetPage(
          name: Paths.AUTO_TRANSACTIONS,
          page: () => const AutoTransactionsPage(),
        ),
        GetPage(
          name: Paths.BANK_MAIL_SETTINGS,
          page: () => const BankMailSettingsPage(),
        ),
        GetPage(
          name: Paths.PRO,
          page: () => const ProPage(),
        ),
      ],
    ),
  ];
}
