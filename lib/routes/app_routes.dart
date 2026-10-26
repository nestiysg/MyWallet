// Path segments — used internally in AppPages children
// ignore_for_file: constant_identifier_names

abstract class Paths {
  static const String SPLASH = '/splash';
  static const String LOGIN = '/login';
  static const String ONBOARDING = '/onboarding';
  static const String REGISTER = '/register';
  static const String FORGOT_PASSWORD = '/forgot-password';
  static const String HOME = '/home';
  static const String DASHBOARD = '/dashboard';
  static const String CREATE_FINANCE_GROUP = '/create-finance-group';
  static const String ADD_FINANCE_ITEM = '/add-finance-item';
  static const String WEB_PAGE = '/web-page';
  static const String DELETE_ACCOUNT = '/delete-account';
  static const String SETTINGS = '/settings';
  static const String PROFILE = '/profile';
  static const String NOT_FOUND = '/notfound';
  static const String RECURRING_RULES = '/recurring-rules';
  static const String AUTO_TRANSACTIONS = '/auto-transactions';
  static const String BANK_MAIL_SETTINGS = '/bank-mail-settings';
  static const String PRO = '/pro';
}

// Full navigable routes — use these everywhere with Get.toNamed()
abstract class Routes {
  static const String SPLASH = Paths.SPLASH;
  static const String LOGIN = Paths.LOGIN;
  static const String ONBOARDING = Paths.ONBOARDING;
  static const String REGISTER = Paths.REGISTER;
  static const String FORGOT_PASSWORD = Paths.FORGOT_PASSWORD;
  static const String HOME = Paths.HOME;
  static const String DASHBOARD = Paths.HOME + Paths.DASHBOARD;
  static const String CREATE_FINANCE_GROUP =
      Paths.HOME + Paths.CREATE_FINANCE_GROUP;
  static const String ADD_FINANCE_ITEM = Paths.HOME + Paths.ADD_FINANCE_ITEM;
  static const String RECURRING_RULES = Paths.HOME + Paths.RECURRING_RULES;
  static const String AUTO_TRANSACTIONS = Paths.HOME + Paths.AUTO_TRANSACTIONS;
  static const String BANK_MAIL_SETTINGS = Paths.HOME + Paths.BANK_MAIL_SETTINGS;
  static const String PRO = Paths.HOME + Paths.PRO;
  static String financeItems(String groupId, String groupName) {
    final encodedName = Uri.encodeComponent(groupName);
    return '${Paths.HOME}/finance-items/$groupId/$encodedName';
  }

  static const String WEB_PAGE = Paths.WEB_PAGE;
  static const String DELETE_ACCOUNT = Paths.HOME + Paths.DELETE_ACCOUNT;
  static const String SETTINGS = Paths.HOME + Paths.SETTINGS;
  static const String PROFILE = Paths.HOME + Paths.PROFILE;
  static const String NOT_FOUND = Paths.NOT_FOUND;
}

// Backwards-compatible alias
typedef AppRoutes = Routes;
