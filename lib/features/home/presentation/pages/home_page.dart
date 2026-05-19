import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../dashboard/presentation/pages/dashboard_page.dart';
import '../../../formations/presentation/pages/enrolled_formations_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../controllers/home_controller.dart';

/// الصفحة الرئيسية
class HomePage extends GetView<HomeController> {
  const HomePage({super.key});

  static const _pages = <Widget>[
    _DashboardPageWrapper(),
    EnrolledFormationsPage(),
    ProfilePage(),
    SettingsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    final isWeb = ResponsiveHelper.isTablet(context);

    if (isWeb) {
      // Web/tablette : NavigationRail à droite (RTL : premier enfant = droite)
      return Scaffold(
        body: Row(
          children: [
            Obx(() => NavigationRail(
              selectedIndex: controller.currentIndex.value,
              onDestinationSelected: controller.changePage,
              labelType: NavigationRailLabelType.all,
              backgroundColor: AppTheme.surfaceColor,
              selectedIconTheme: const IconThemeData(color: AppTheme.primaryColor),
              selectedLabelTextStyle: const TextStyle(
                color: AppTheme.primaryColor,
                fontWeight: FontWeight.w600,
              ),
              unselectedIconTheme: IconThemeData(color: AppTheme.textLight),
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: Text(AppStrings.home),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.explore_outlined),
                  selectedIcon: Icon(Icons.explore),
                  label: Text(AppStrings.myCourses),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: Text(AppStrings.profile),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: Text(AppStrings.settings),
                ),
              ],
            )),
            const VerticalDivider(thickness: 1, width: 1),
            Expanded(
              child: Obx(() => IndexedStack(
                index: controller.currentIndex.value,
                children: _pages,
              )),
            ),
          ],
        ),
      );
    }

    // Téléphone : barre de navigation en bas
    return Scaffold(
      body: Obx(() => IndexedStack(
        index: controller.currentIndex.value,
        children: _pages,
      )),
      bottomNavigationBar: Obx(() => Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: AppTheme.textPrimary.withOpacity(0.06),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: controller.currentIndex.value,
          onTap: controller.changePage,
          selectedItemColor: AppTheme.primaryColor,
          unselectedItemColor: AppTheme.textLight,
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppTheme.surfaceColor,
          elevation: 0,
          selectedLabelStyle: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: ResponsiveHelper.sp(context, 12),
          ),
          unselectedLabelStyle: TextStyle(
            fontSize: ResponsiveHelper.sp(context, 11),
          ),
          iconSize: ResponsiveHelper.iconSize(context, 24),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard),
              label: AppStrings.home,
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.explore_outlined),
              activeIcon: Icon(Icons.explore),
              label: AppStrings.myCourses,
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: AppStrings.profile,
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.settings_outlined),
              activeIcon: Icon(Icons.settings),
              label: AppStrings.settings,
            ),
          ],
        ),
      )),
    );
  }
}

class _DashboardPageWrapper extends StatelessWidget {
  const _DashboardPageWrapper();

  @override
  Widget build(BuildContext context) => DashboardPage();
}
