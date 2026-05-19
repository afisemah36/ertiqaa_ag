import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../core/utils/responsive_layout.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../controllers/profile_controller.dart';

/// صفحة الملف الشخصي
class ProfilePage extends GetView<ProfileController> {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Obx(() {
        if (controller.isLoading.value && controller.profile.value == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final profile = controller.profile.value;
        if (profile == null) return const Center(child: Text('لا يوجد ملف شخصي'));

        return SingleChildScrollView(
          child: Column(
            children: [
              _buildHeader(context, profile),
              ResponsiveConstrainedBox(
                child: Column(
                  children: [
                    _buildStats(context, profile),
                    _buildMenuItems(context),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildHeader(BuildContext context, profile) {
    final avatarRadius = ResponsiveHelper.value<double>(context, phone: 50, tablet7: 65, tablet10: 75);
    
    return Container(
      padding: ResponsiveHelper.scaledPadding(context, left: 20, top: 50, right: 20, bottom: 30),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Image.asset(
                'assets/images/logo.png',
                height: ResponsiveHelper.value<double>(context, phone: 30, tablet7: 40, tablet10: 48),
                fit: BoxFit.contain,
              ),
            ],
          ),
          SizedBox(height: ResponsiveHelper.wp(context, 10)),
          CircleAvatar(
            radius: avatarRadius,
            backgroundImage: (profile.avatar != null && profile.avatar!.isNotEmpty)
                ? CachedNetworkImageProvider(profile.avatar!)
                : null,
            child: (profile.avatar == null || profile.avatar!.isEmpty)
                ? Text(
                    profile.name.isNotEmpty ? profile.name[0] : '?', 
                    style: TextStyle(fontSize: ResponsiveHelper.sp(context, 32)),
                  )
                : null,
          ),
          SizedBox(height: ResponsiveHelper.wp(context, 16)),
          Text(
            profile.name,
            style: TextStyle(
              fontSize: ResponsiveHelper.sp(context, 24),
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          SizedBox(height: ResponsiveHelper.wp(context, 4)),
          Text(
            profile.email,
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: ResponsiveHelper.sp(context, 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats(BuildContext context, profile) {
    return Container(
      margin: ResponsiveHelper.scaledAllPadding(context, 20),
      padding: ResponsiveHelper.scaledAllPadding(context, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StatColumn(value: '${profile.enrolledCount}', label: 'مسجل', context: context),
          _StatColumn(value: '${profile.completedCount}', label: 'مكتمل', context: context),
          _StatColumn(value: '${profile.certificatesCount}', label: 'شهادات', context: context),
        ],
      ),
    );
  }

  Widget _buildMenuItems(BuildContext context) {
    return Padding(
      padding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 20),
      child: Column(
        children: [
          _MenuItem(icon: Icons.edit_outlined, title: AppStrings.editProfile, onTap: () => Get.toNamed(AppRoutes.editProfile), context: context),
          _MenuItem(icon: Icons.bar_chart_outlined, title: 'متابعة الأداء', onTap: () => Get.toNamed(AppRoutes.performance), context: context),
          _MenuItem(icon: Icons.school_outlined, title: AppStrings.myCourses, onTap: () => Get.toNamed(AppRoutes.enrolledFormations), context: context),
          _MenuItem(icon: Icons.workspace_premium_outlined, title: AppStrings.certificates, onTap: () => Get.toNamed(AppRoutes.certificates), context: context),
          _MenuItem(icon: Icons.notifications_outlined, title: AppStrings.notifications, onTap: () => Get.toNamed(AppRoutes.notifications), context: context),
          _MenuItem(icon: Icons.help_outline, title: AppStrings.support, onTap: () => Get.toNamed(AppRoutes.support), context: context),
          _MenuItem(
            icon: Icons.logout,
            title: AppStrings.logout,
            isDestructive: true,
            onTap: () => Get.find<AuthController>().logout(),
            context: context,
          ),
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String value;
  final String label;
  final BuildContext context;
  const _StatColumn({required this.value, required this.label, required this.context});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: ResponsiveHelper.sp(context, 24),
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryColor,
          ),
        ),
        SizedBox(height: ResponsiveHelper.wp(context, 4)),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: ResponsiveHelper.sp(context, 14),
          ),
        ),
      ],
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool isDestructive;
  final BuildContext context;
  const _MenuItem({required this.icon, required this.title, required this.onTap, this.isDestructive = false, required this.context});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: ResponsiveHelper.wp(context, 12)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
      ),
      child: ListTile(
        contentPadding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 16, vertical: 4),
        leading: Icon(
          icon,
          color: isDestructive ? Colors.red : AppTheme.primaryColor,
          size: ResponsiveHelper.iconSize(context, 24),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isDestructive ? Colors.red : null,
            fontWeight: FontWeight.w500,
            fontSize: ResponsiveHelper.sp(context, 15),
          ),
        ),
        trailing: Icon(Icons.arrow_back_ios, size: ResponsiveHelper.iconSize(context, 16), color: Colors.grey.shade400),
        onTap: onTap,
      ),
    );
  }
}
