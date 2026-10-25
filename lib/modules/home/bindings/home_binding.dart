import 'package:get/get.dart';
import 'package:my_wallet/modules/dashboard/controllers/cashflow_chart_controller.dart';
import 'package:my_wallet/modules/finance/bindings/finance_binding.dart';
import 'package:my_wallet/modules/home/controllers/nav_controller.dart';
import 'package:my_wallet/modules/settings/bindings/settings_binding.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => NavController());
    FinanceBinding().dependencies();
    // The home page's cashflow graph (needs FinanceController).
    Get.lazyPut(() => CashflowChartController());
    SettingsBinding().dependencies();
  }
}
