import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../core/utils/responsive_layout.dart';
import '../controllers/formations_controller.dart';

/// Enrolled Formations Page - My Formations
class EnrolledFormationsPage extends GetView<FormationsController> {
  const EnrolledFormationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    // loadEnrolledFormations is already called in controller's onInit()
    // Only force reload if we navigated back and want fresh data:
    // WidgetsBinding.instance.addPostFrameCallback((_) => controller.loadEnrolledFormations());
    
    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.myCourses,
          style: TextStyle(fontSize: ResponsiveHelper.sp(context, 20)),
        ),
        centerTitle: true,
        leadingWidth: ResponsiveHelper.value<double>(context, phone: 70, tablet7: 80, tablet10: 90),
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Image.asset(
            'assets/images/logo.png',
            height: ResponsiveHelper.value<double>(context, phone: 30, tablet7: 38, tablet10: 44),
            fit: BoxFit.contain,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.search, size: ResponsiveHelper.iconSize(context, 24)),
            onPressed: () => Get.toNamed(AppRoutes.formations),
          ),
        ],
      ),
      body: Column(
        children: [
          // Type filter chips
          _buildTypeFilterChips(context),
          // Content
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }

              if (controller.enrolledFormations.isEmpty) {
                return _buildEmptyState(context);
              }

              final columns = ResponsiveHelper.gridColumns(context);

              return RefreshIndicator(
                onRefresh: controller.loadEnrolledFormations,
                child: columns > 1
                    ? GridView.builder(
                        padding: ResponsiveHelper.scaledAllPadding(context, 16),
                        itemCount: controller.enrolledFormations.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisSpacing: ResponsiveHelper.wp(context, 16),
                          crossAxisSpacing: ResponsiveHelper.wp(context, 16),
                          childAspectRatio: ResponsiveHelper.value<double>(context, phone: 1.0, tablet7: 0.78, tablet10: 0.82),
                        ),
                        itemBuilder: (context, index) {
                          final enrollment = controller.enrolledFormations[index];
                          return _EnrollmentCard(
                            enrollment: enrollment,
                            onTap: () => Get.toNamed(
                              AppRoutes.myFormationDetails.replaceFirst(':id', enrollment.formationId),
                            ),
                          );
                        },
                      )
                    : ListView.builder(
                        padding: ResponsiveHelper.scaledAllPadding(context, 16),
                        itemCount: controller.enrolledFormations.length,
                        itemBuilder: (context, index) {
                          final enrollment = controller.enrolledFormations[index];
                          return _EnrollmentCard(
                            enrollment: enrollment,
                            onTap: () => Get.toNamed(
                              AppRoutes.myFormationDetails.replaceFirst(':id', enrollment.formationId),
                            ),
                          );
                        },
                      ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeFilterChips(BuildContext context) {
    return Container(
      padding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 16, vertical: 12),
      child: Obx(() {
        // Access observable directly to ensure GetX detects the dependency
        final selectedTypeValue = controller.selectedEnrolledType.value;
        
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: FormationsController.typeOptions.map((option) {
              final isSelected = selectedTypeValue == option['value'];
              return Padding(
                padding: EdgeInsets.only(left: ResponsiveHelper.wp(context, 8)),
                child: FilterChip(
                  label: Text(
                    option['label']!,
                    style: TextStyle(fontSize: ResponsiveHelper.sp(context, 13)),
                  ),
                  selected: isSelected,
                  onSelected: (_) => controller.selectEnrolledType(option['value']!),
                  backgroundColor: Colors.grey.shade100,
                  selectedColor: AppTheme.primaryColor.withOpacity(0.2),
                  labelStyle: TextStyle(
                    color: isSelected ? AppTheme.primaryColor : Colors.grey.shade700,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  checkmarkColor: AppTheme.primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: isSelected ? AppTheme.primaryColor : Colors.transparent,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: ResponsiveHelper.scaledAllPadding(context, 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(ResponsiveHelper.wp(context, 24)),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.school_outlined,
                size: ResponsiveHelper.iconSize(context, 60),
                color: AppTheme.primaryColor,
              ),
            ),
            SizedBox(height: ResponsiveHelper.wp(context, 24)),
            Text(
              'لا توجد دورات مسجلة',
              style: TextStyle(
                fontSize: ResponsiveHelper.sp(context, 22),
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: ResponsiveHelper.wp(context, 12)),
            Text(
              'لم تسجل في أي دورة بعد.\nاكتشف دوراتنا وابدأ رحلة التعلم!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
                height: 1.5,
                fontSize: ResponsiveHelper.sp(context, 14),
              ),
            ),
            SizedBox(height: ResponsiveHelper.wp(context, 32)),
            ElevatedButton.icon(
              onPressed: () => Get.toNamed(AppRoutes.formations),
              icon: Icon(Icons.explore, size: ResponsiveHelper.iconSize(context, 20)),
              label: Text(
                'استكشف الدورات',
                style: TextStyle(fontSize: ResponsiveHelper.sp(context, 15)),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                padding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EnrollmentCard extends StatelessWidget {
  final dynamic enrollment;
  final VoidCallback onTap;

  const _EnrollmentCard({
    required this.enrollment,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final thumbnailHeight = ResponsiveHelper.value<double>(context, phone: 140, tablet7: 120, tablet10: 130);

    return Container(
      margin: ResponsiveHelper.isPhone(context)
          ? EdgeInsets.only(bottom: ResponsiveHelper.wp(context, 16))
          : EdgeInsets.zero,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              child: Stack(
                children: [
                  enrollment.formationThumbnail != null
                      ? Image.network(
                          enrollment.formationThumbnail!,
                          height: thumbnailHeight,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _buildPlaceholder(context, thumbnailHeight),
                        )
                      : _buildPlaceholder(context, thumbnailHeight),
                  // Gradient overlay
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.6),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Completion badge
                  if (enrollment.isCompleted)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.success,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_circle, color: Colors.white, size: ResponsiveHelper.iconSize(context, 16)),
                            const SizedBox(width: 4),
                            Text(
                              'مكتملة',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: ResponsiveHelper.sp(context, 12),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  // Type badge + Progress percentage
                  if (!enrollment.isCompleted)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Type badge
                          if (enrollment.formationType != null && enrollment.formationType!.isNotEmpty)
                            Container(
                              padding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 10, vertical: 6),
                              margin: const EdgeInsets.only(left: 8),
                              decoration: BoxDecoration(
                                color: _getTypeBadgeColor(enrollment.formationType!).withOpacity(0.9),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(_getTypeBadgeIcon(enrollment.formationType!), color: Colors.white, size: ResponsiveHelper.iconSize(context, 14)),
                                  const SizedBox(width: 4),
                                  Text(
                                    _getTypeBadgeLabel(enrollment.formationType!),
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: ResponsiveHelper.sp(context, 11),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          // Progress
                          Container(
                            padding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.9),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.trending_up, color: AppTheme.primaryColor, size: ResponsiveHelper.iconSize(context, 16)),
                                const SizedBox(width: 4),
                                Text(
                                  '${(enrollment.progress * 100).toInt()}%',
                                  style: TextStyle(
                                    color: AppTheme.primaryColor,
                                    fontSize: ResponsiveHelper.sp(context, 12),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            // Content
            Padding(
              padding: ResponsiveHelper.scaledAllPadding(context, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    enrollment.formationTitle,
                    style: TextStyle(
                      fontSize: ResponsiveHelper.sp(context, 17),
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: ResponsiveHelper.wp(context, 16)),
                  // Progress bar
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  AppStrings.yourProgress,
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: ResponsiveHelper.sp(context, 12),
                                  ),
                                ),
                                Text(
                                  '${(enrollment.progress * 100).toInt()}%',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: ResponsiveHelper.sp(context, 14),
                                    color: enrollment.isCompleted
                                        ? AppTheme.success
                                        : AppTheme.primaryColor,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: ResponsiveHelper.wp(context, 8)),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: enrollment.progress,
                                minHeight: ResponsiveHelper.value<double>(context, phone: 8, tablet7: 10, tablet10: 12),
                                backgroundColor: Colors.grey.shade200,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  enrollment.isCompleted
                                      ? AppTheme.success
                                      : AppTheme.primaryColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: ResponsiveHelper.wp(context, 16)),
                      Container(
                        padding: EdgeInsets.all(ResponsiveHelper.wp(context, 12)),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          enrollment.isCompleted ? Icons.replay : Icons.play_arrow,
                          color: Colors.white,
                          size: ResponsiveHelper.iconSize(context, 24),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholder(BuildContext context, double height) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryColor.withOpacity(0.3),
            AppTheme.secondaryColor.withOpacity(0.3),
          ],
        ),
      ),
      child: Center(
        child: Icon(Icons.school, size: ResponsiveHelper.iconSize(context, 50), color: Colors.white),
      ),
    );
  }

  Color _getTypeBadgeColor(String type) {
    switch (type) {
      case 'batches': return const Color(0xFF1565C0);
      case 'individuals': return const Color(0xFFE65100);
      case 'sessions': return const Color(0xFF00796B);
      default: return const Color(0xFF00796B);
    }
  }

  IconData _getTypeBadgeIcon(String type) {
    switch (type) {
      case 'batches': return Icons.groups;
      case 'individuals': return Icons.person;
      case 'sessions': return Icons.school;
      default: return Icons.school;
    }
  }

  String _getTypeBadgeLabel(String type) {
    switch (type) {
      case 'batches': return 'دفعة';
      case 'individuals': return 'فردي';
      case 'sessions': return 'دورة';
      default: return 'دورة';
    }
  }
}
