import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../core/utils/responsive_layout.dart';
import '../controllers/settings_controller.dart';

/// صفحة الإعدادات
class SettingsPage extends GetView<SettingsController> {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.settings,
          style: TextStyle(fontSize: ResponsiveHelper.sp(context, 20)),
        ),
        centerTitle: true,
      ),
      body: Obx(() => ResponsiveConstrainedBox(
        child: ListView(
          padding: ResponsiveHelper.scaledAllPadding(context, 16),
          children: [

            _buildSection(
              context: context,
              title: AppStrings.language,
              children: [
                _buildLanguageTile(context),
              ],
            ),
            SizedBox(height: ResponsiveHelper.wp(context, 24)),
            _buildSection(
              context: context,
              title: AppStrings.notifications,
              children: [
                _buildSwitchTile(
                  context: context,
                  icon: Icons.notifications_outlined,
                  title: AppStrings.pushNotifications,
                  subtitle: 'استلام الإشعارات',
                  value: controller.settings.value.notificationsEnabled,
                  onChanged: controller.toggleNotifications,
                ),
              ],
            ),
            SizedBox(height: ResponsiveHelper.wp(context, 24)),
            _buildSection(
              context: context,
              title: 'معلومات',
              children: [
                _buildActionTile(
                  context: context,
                  icon: Icons.info_outline,
                  title: AppStrings.about,
                  subtitle: 'الإصدار 1.0.0',
                  onTap: controller.showAbout,
                ),
                _buildActionTile(
                  context: context,
                  icon: Icons.description_outlined,
                  title: AppStrings.termsOfService,
                  onTap: () {},
                ),
                _buildActionTile(
                  context: context,
                  icon: Icons.privacy_tip_outlined,
                  title: AppStrings.privacyPolicy,
                  onTap: () {},
                ),
              ],
            ),
            // HIDDEN: Delete account section - uncomment to restore
            // const SizedBox(height: 24),
            // _buildSection(
            //   title: 'الحساب',
            //   children: [
            //     _buildActionTile(
            //       icon: Icons.delete_outline,
            //       title: 'حذف حسابي',
            //       titleColor: Colors.red,
            //       onTap: controller.deleteAccount,
            //     ),
            //   ],
            // ),
            SizedBox(height: ResponsiveHelper.wp(context, 40)),
          ],
        ),
      )),
    );
  }

  Widget _buildSection({required BuildContext context, required String title, required List<Widget> children}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: TextStyle(
            fontSize: ResponsiveHelper.sp(context, 12),
            fontWeight: FontWeight.bold,
            color: Colors.grey.shade600,
            letterSpacing: 1.2,
          ),
        ),
        SizedBox(height: ResponsiveHelper.wp(context, 12)),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
              ),
            ],
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildSwitchTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    String? subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return ListTile(
      contentPadding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 16, vertical: 4),
      leading: Container(
        padding: EdgeInsets.all(ResponsiveHelper.wp(context, 8)),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppTheme.primaryColor, size: ResponsiveHelper.iconSize(context, 24)),
      ),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w500, fontSize: ResponsiveHelper.sp(context, 15))),
      subtitle: subtitle != null ? Text(subtitle, style: TextStyle(fontSize: ResponsiveHelper.sp(context, 13))) : null,
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: AppTheme.primaryColor,
      ),
    );
  }

  Widget _buildActionTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    String? subtitle,
    Color? titleColor,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 16, vertical: 4),
      leading: Container(
        padding: EdgeInsets.all(ResponsiveHelper.wp(context, 8)),
        decoration: BoxDecoration(
          color: (titleColor ?? AppTheme.primaryColor).withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: titleColor ?? AppTheme.primaryColor, size: ResponsiveHelper.iconSize(context, 24)),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w500,
          color: titleColor,
          fontSize: ResponsiveHelper.sp(context, 15),
        ),
      ),
      subtitle: subtitle != null ? Text(subtitle, style: TextStyle(fontSize: ResponsiveHelper.sp(context, 13))) : null,
      trailing: Icon(Icons.arrow_back_ios, size: ResponsiveHelper.iconSize(context, 16), color: Colors.grey.shade400),
      onTap: onTap,
    );
  }

  Widget _buildLanguageTile(BuildContext context) {
    return Obx(() => ListTile(
      contentPadding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 16, vertical: 4),
      leading: Container(
        padding: EdgeInsets.all(ResponsiveHelper.wp(context, 8)),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(Icons.language, color: AppTheme.primaryColor, size: ResponsiveHelper.iconSize(context, 24)),
      ),
      title: Text(AppStrings.language, style: TextStyle(fontWeight: FontWeight.w500, fontSize: ResponsiveHelper.sp(context, 15))),
      subtitle: Text(
        controller.settings.value.language == 'ar' ? 'العربية' : 'English',
        style: TextStyle(fontSize: ResponsiveHelper.sp(context, 13)),
      ),
      trailing: Container(
        padding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: controller.settings.value.language,
            isDense: true,
            icon: const Icon(Icons.arrow_drop_down, color: AppTheme.primaryColor),
            items: const [
              DropdownMenuItem(value: 'ar', child: Text('🇸🇦 AR')),
              DropdownMenuItem(value: 'en', child: Text('🇬🇧 EN')),
            ],
            onChanged: (value) {
              if (value != null) controller.setLanguage(value);
            },
          ),
        ),
      ),
    ));
  }
}
