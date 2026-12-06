// lib/modules/home/home_page.dart

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../routes/app_routes.dart';
import '../../shared/widgets/custom_button.dart';
import '../../shared/widgets/glass_background.dart';
import '../../theme/theme.dart';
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
        // A floating glass bar for the tabs.
        bottomNavigationBar: Container(
          color: AppTheme.backgroundColor,
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: 8),
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              decoration: AppTheme.glass(radius: 24),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: BottomNavigationBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            currentIndex: selectedIndex,
            onTap: (index) {
              controller.changePage(index);
            },
            type: BottomNavigationBarType.fixed,
            selectedItemColor: AppTheme.primaryColor,
            unselectedItemColor: AppTheme.greyColor,
            selectedLabelStyle: const TextStyle(
              fontFamily: 'Manrope',
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
            unselectedLabelStyle: const TextStyle(
              fontFamily: 'Manrope',
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
            items: navItems.asMap().entries.map((entry) {
              final index = entry.key;
              final item = entry.value;
              return BottomNavigationBarItem(
                icon: SvgPicture.asset(
                  item.assetPath,
                  width: 22,
                  height: 22,
                  colorFilter: ColorFilter.mode(
                    selectedIndex == index
                        ? AppTheme.primaryColor
                        : AppTheme.greyColor,
                    BlendMode.srcIn,
                  ),
                ),
                label: item.label,
              );
            }).toList(),
                ),
              ),
            ),
          ),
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
