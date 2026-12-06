// lib/modules/home/home_page.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../routes/app_routes.dart';
import '../../shared/widgets/custom_button.dart';
import '../../shared/widgets/glass_background.dart';
import '../../shared/widgets/glass_tab_bar.dart';
import '../dashboard/pages/dashboard_page.dart';
import '../finance/models/finance_group_model.dart';
import '../finance/pages/finance_page.dart';
import '../settings/pages/settings_page.dart';
import 'controllers/nav_controller.dart';

class HomePage extends GetView<NavController> {
  const HomePage({super.key});

  static const _navItems = [
    _NavItem(label: 'Home', assetPath: 'assets/images/home.svg'),
    _NavItem(label: 'Expenses', assetPath: 'assets/images/expenses.svg'),
    _NavItem(label: 'Income', assetPath: 'assets/images/income.svg'),
    _NavItem(label: 'Settings', assetPath: 'assets/images/settings.svg'),
  ];

  Widget _buildTabPage(int index) {
    switch (index) {
      case NavController.homeTab:
        return const DashboardPage();
      case NavController.expensesTab:
        return const FinancePage(type: FinanceGroupType.expenses);
      case NavController.incomeTab:
        return const FinancePage(type: FinanceGroupType.income);
      case NavController.settingsTab:
        return const SettingsPage();
      default:
        return const DashboardPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      const navItems = _navItems;
      final selectedIndex = controller.currentIndex.value
          .clamp(0, navItems.length - 1)
          .toInt();

      final financeType = switch (selectedIndex) {
        NavController.expensesTab => FinanceGroupType.expenses,
        NavController.incomeTab => FinanceGroupType.income,
        _ => null,
      };

      return Scaffold(
        // Add an expense or income straight from its tab, choosing the
        // group on the add page (same button as inside a group).
        floatingActionButton: financeType == null
            ? null
            : AddFab(
                onPressed: () => Get.toNamed(
                  Routes.ADD_FINANCE_ITEM,
                  arguments: {'type': financeType},
                ),
                tooltip: financeType == FinanceGroupType.expenses
                    ? 'Add expense'
                    : 'Add income',
              ),
        body: GlassBackground(
          child: KeyedSubtree(
            key: ValueKey(selectedIndex),
            child: _buildTabPage(selectedIndex),
          ),
        ),
        // A floating glass bar for the tabs (like WhatsApp's); the content
        // scrolls on behind it.
        extendBody: true,
        bottomNavigationBar: GlassTabBar(
          tabs: [for (final item in navItems) GlassTab(label: item.label, assetPath: item.assetPath)],
          selected: selectedIndex,
          onSelect: controller.changePage,
        ),
      );
    });
  }
}

class _NavItem {
  const _NavItem({required this.label, required this.assetPath});

  final String label;
  final String assetPath;
}
