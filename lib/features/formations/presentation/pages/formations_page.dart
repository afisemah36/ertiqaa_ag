import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../core/utils/responsive_layout.dart';
import '../controllers/formations_controller.dart';
import '../widgets/formation_card.dart';
import '../../../home/presentation/controllers/home_controller.dart';

/// صفحة الدورات المتاحة
class FormationsPage extends GetView<FormationsController> {
  FormationsPage({super.key});

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: _buildQuickActionsDrawer(context),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            _buildSearchBar(context),
            SizedBox(height: ResponsiveHelper.wp(context, 12)),
            _buildTypeFilter(context),
            SizedBox(height: ResponsiveHelper.wp(context, 16)),
            Expanded(child: _buildFormationsList(context)),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavBar(context),
    );
  }

  /// Bottom navigation bar — same style as dashboard (home_page.dart)
  Widget _buildBottomNavBar(BuildContext context) {
    return Container(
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
        currentIndex: 1, // "Découvrir" is not in the main tabs, but visually highlight nothing or closest
        onTap: (index) {
          // Navigate back to HomePage and switch to the correct tab
          switch (index) {
            case 0:
              Get.offAllNamed('/home'); // Dashboard
              break;
            case 1:
              Get.back(); // Already on formations/discover
              break;
            case 2:
              Get.offAllNamed('/home');
              // Switch to profile tab
              if (Get.isRegistered<HomeController>()) {
                Get.find<HomeController>().changePage(2);
              }
              break;
            case 3:
              Get.offAllNamed('/home');
              if (Get.isRegistered<HomeController>()) {
                Get.find<HomeController>().changePage(3);
              }
              break;
          }
        },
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
    );
  }

  /// Type filter chips (دفعات / دورات / فردي)
  Widget _buildTypeFilter(BuildContext context) {
    return SizedBox(
      height: ResponsiveHelper.value<double>(context, phone: 45, tablet7: 50, tablet10: 55),
      child: Obx(() {
        // Access the observable directly to ensure GetX detects the dependency
        final selectedTypeValue = controller.selectedType.value;
        
        return ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 20),
          itemCount: FormationsController.typeOptions.length,
          separatorBuilder: (_, __) => SizedBox(width: ResponsiveHelper.wp(context, 10)),
          itemBuilder: (context, index) {
            final option = FormationsController.typeOptions[index];
            final isSelected = selectedTypeValue == option['value'];
            return GestureDetector(
              onTap: () => controller.selectType(option['value']!),
              child: Container(
                padding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? AppTheme.primaryColor : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? AppTheme.primaryColor : Colors.grey.shade300,
                  ),
                  boxShadow: isSelected ? [
                    BoxShadow(
                      color: AppTheme.primaryColor.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ] : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _getTypeIcon(option['value']!),
                      size: ResponsiveHelper.iconSize(context, 18),
                      color: isSelected ? Colors.white : AppTheme.textSecondary,
                    ),
                    SizedBox(width: ResponsiveHelper.wp(context, 6)),
                    Text(
                      option['label']!,
                      style: TextStyle(
                        color: isSelected ? Colors.white : AppTheme.textPrimary,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        fontSize: ResponsiveHelper.sp(context, 14),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      }),
    );
  }

  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'batches':
        return Icons.groups;
      case 'sessions':
        return Icons.play_circle_outline;
      case 'individuals':
        return Icons.person;
      default:
        return Icons.apps;
    }
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: ResponsiveHelper.scaledPadding(context, left: 20, top: 16, right: 20, bottom: 8),
      child: Row(
        children: [
          // Menu button to open drawer
          Container(
            width: ResponsiveHelper.value<double>(context, phone: 44, tablet7: 50, tablet10: 54),
            height: ResponsiveHelper.value<double>(context, phone: 44, tablet7: 50, tablet10: 54),
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: Icon(Icons.menu, color: Colors.white, size: ResponsiveHelper.iconSize(context, 22)),
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            ),
          ),
          SizedBox(width: ResponsiveHelper.wp(context, 12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'استكشف الدورات',
                  style: TextStyle(
                    fontSize: ResponsiveHelper.sp(context, 24),
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                Text(
                  'ابحث عن دورتك التالية',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: ResponsiveHelper.sp(context, 13),
                  ),
                ),
              ],
            ),
          ),
          // Logo (top left in RTL)
          Image.asset(
            'assets/images/logo.png',
            height: ResponsiveHelper.value<double>(context, phone: 36, tablet7: 44, tablet10: 50),
            fit: BoxFit.contain,
          ),
          SizedBox(width: ResponsiveHelper.wp(context, 12)),
          Container(
            padding: EdgeInsets.all(ResponsiveHelper.wp(context, 12)),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.school_outlined,
              color: AppTheme.primaryColor,
              size: ResponsiveHelper.iconSize(context, 24),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 20),
      child: ResponsiveConstrainedBox(
        maxWidth: ResponsiveHelper.value<double?>(context, phone: null, tablet7: 600, tablet10: 700),
        child: TextField(
          controller: controller.searchController,
          onChanged: (value) => controller.search(value),
          style: TextStyle(fontSize: ResponsiveHelper.sp(context, 14)),
          decoration: InputDecoration(
            hintText: '${AppStrings.searchCourses}',
            prefixIcon: const Icon(Icons.search, color: AppTheme.textSecondary),
            filled: true,
            fillColor: Colors.grey.shade100,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            contentPadding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 20, vertical: 16),
          ),
        ),
      ),
    );
  }

  Widget _buildFormationsList(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }

      if (controller.formations.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search_off, size: ResponsiveHelper.iconSize(context, 64), color: Colors.grey.shade400),
              SizedBox(height: ResponsiveHelper.wp(context, 16)),
              Text(
                AppStrings.noCourses,
                style: TextStyle(
                  fontSize: ResponsiveHelper.sp(context, 18),
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        );
      }

      final columns = ResponsiveHelper.gridColumns(context);

      return RefreshIndicator(
        onRefresh: controller.refresh,
        child: columns > 1
            ? GridView.builder(
                padding: ResponsiveHelper.scaledAllPadding(context, 20),
                itemCount: controller.formations.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: ResponsiveHelper.wp(context, 16),
                  crossAxisSpacing: ResponsiveHelper.wp(context, 16),
                  childAspectRatio: ResponsiveHelper.value<double>(context, phone: 1.0, tablet7: 0.75, tablet10: 0.8),
                ),
                itemBuilder: (context, index) {
                  final formation = controller.formations[index];
                  return FormationCard(
                    formation: formation,
                    onTap: () => controller.goToDetails(formation.id),
                  );
                },
              )
            : ListView.builder(
                padding: ResponsiveHelper.scaledAllPadding(context, 20),
                itemCount: controller.formations.length,
                itemBuilder: (context, index) {
                  final formation = controller.formations[index];
                  return FormationCard(
                    formation: formation,
                    onTap: () => controller.goToDetails(formation.id),
                  );
                },
              ),
      );
    });
  }
  Widget _buildQuickActionsDrawer(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drawer header
            Container(
              width: double.infinity,
              padding: ResponsiveHelper.scaledAllPadding(context, 20),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Logo in top left
                  Image.asset(
                    'assets/images/logo.png',
                    height: ResponsiveHelper.value<double>(context, phone: 40, tablet7: 48, tablet10: 54),
                    fit: BoxFit.contain,
                  ),
                  SizedBox(height: ResponsiveHelper.wp(context, 12)),
                  Text(
                    'إجراءات سريعة',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: ResponsiveHelper.sp(context, 20),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'الوصول السريع للميزات',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: ResponsiveHelper.sp(context, 13),
                    ),
                  ),
                ],
              ),
            ),
            // Menu items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _DrawerMenuItem(
                    icon: Icons.explore,
                    label: 'اكتشاف الدورات',
                    subtitle: 'استعرض الدورات المتاحة',
                    color: AppTheme.primaryColor,
                    onTap: () {
                      Get.back();
                      Get.toNamed('/formations');
                    },
                  ),
                  const Divider(),
                  _DrawerMenuItem(
                    icon: Icons.workspace_premium,
                    label: 'الشهادات',
                    subtitle: 'عرض شهاداتك',
                    color: AppTheme.warning,
                    onTap: () {
                      Get.back();
                      Get.toNamed('/certificates');
                    },
                  ),
                  _DrawerMenuItem(
                    icon: Icons.notifications,
                    label: 'الإشعارات',
                    subtitle: 'التحديثات والتنبيهات',
                    color: AppTheme.info,
                    onTap: () {
                      Get.back();
                      Get.toNamed('/notifications');
                    },
                  ),
                  _DrawerMenuItem(
                    icon: Icons.bar_chart,
                    label: 'الأداء',
                    subtitle: 'إحصائيات التعلم',
                    color: Colors.purple,
                    onTap: () {
                      Get.back();
                      Get.toNamed('/performance');
                    },
                  ),
                  const Divider(),
                  _DrawerMenuItem(
                    icon: Icons.person,
                    label: 'الملف الشخصي',
                    subtitle: 'إعدادات الحساب',
                    color: AppTheme.secondaryColor,
                    onTap: () {
                      Get.back();
                      Get.toNamed('/profile');
                    },
                  ),
                  _DrawerMenuItem(
                    icon: Icons.support_agent,
                    label: 'الدعم',
                    subtitle: 'المساعدة والتواصل',
                    color: Colors.teal,
                    onTap: () {
                      Get.back();
                      Get.toNamed('/support');
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerMenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _DrawerMenuItem({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: ResponsiveHelper.value<double>(context, phone: 40, tablet7: 46, tablet10: 50),
        height: ResponsiveHelper.value<double>(context, phone: 40, tablet7: 46, tablet10: 50),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: ResponsiveHelper.iconSize(context, 22)),
      ),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: ResponsiveHelper.sp(context, 14),
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: Colors.grey.shade600,
          fontSize: ResponsiveHelper.sp(context, 11),
        ),
      ),
      trailing: Icon(
        Icons.arrow_forward_ios,
        size: ResponsiveHelper.iconSize(context, 14),
        color: Colors.grey.shade400,
      ),
      onTap: onTap,
    );
  }
}
