import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/notification.dart';

class NotificationDetailPage extends StatelessWidget {
  const NotificationDetailPage({super.key});

  // ── helpers ───────────────────────────────────────────────────────────────

  IconData _icon(String type) {
    switch (type) {
      case 'session':
      case 'info':         return Icons.info_outline_rounded;
      case 'exam':
      case 'warning':      return Icons.warning_amber_rounded;
      case 'enrollment':   return Icons.school_outlined;
      case 'certificate':  return Icons.workspace_premium_outlined;
      case 'today_lesson': return Icons.today_rounded;
      case 'delayed':
      case 'homework':     return Icons.assignment_late_outlined;
      default:             return Icons.notifications_outlined;
    }
  }

  Color _color(String type) {
    switch (type) {
      case 'exam':
      case 'warning':      return AppTheme.warning;
      case 'delayed':
      case 'homework':     return AppTheme.error;
      case 'enrollment':   return AppTheme.success;
      case 'certificate':  return const Color(0xFFB8860B);
      default:             return AppTheme.primaryColor;
    }
  }

  String _typeLabel(String type) {
    switch (type) {
      case 'session':      return 'حصة دراسية';
      case 'info':         return 'معلومة';
      case 'exam':         return 'اختبار';
      case 'warning':      return 'تحذير';
      case 'enrollment':   return 'تسجيل';
      case 'certificate':  return 'شهادة';
      case 'today_lesson': return 'درس اليوم';
      case 'delayed':      return 'تأخر';
      case 'homework':     return 'واجب';
      default:             return 'إشعار';
    }
  }

  // ── build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final AppNotification notif = Get.arguments as AppNotification;
    final color = _color(notif.type);

    // formatted date strings
    final dateLine = DateFormat('EEEE، d MMMM yyyy', 'ar').format(notif.createdAt);
    final timeLine = DateFormat('HH:mm', 'ar').format(notif.createdAt);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomScrollView(
        slivers: [
          // ── Hero app bar ────────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: color,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Colors.white),
                  onPressed: () => Get.back(),
                ),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: _HeroBackground(color: color, icon: _icon(notif.type)),
            ),
          ),

          // ── Content ─────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Type badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: color.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(_icon(notif.type), size: 14, color: color),
                        const SizedBox(width: 6),
                        Text(
                          _typeLabel(notif.type),
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Title
                  Text(
                    notif.title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                      height: 1.4,
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Date / time row
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.inputFillColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined, size: 16, color: AppTheme.textLight),
                        const SizedBox(width: 8),
                        Text(
                          dateLine,
                          style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                        ),
                        const Spacer(),
                        const Icon(Icons.access_time_rounded, size: 16, color: AppTheme.textLight),
                        const SizedBox(width: 6),
                        Text(
                          timeLine,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Divider with label
                  Row(
                    children: [
                      Container(width: 4, height: 18, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
                      const SizedBox(width: 8),
                      const Text(
                        'محتوى الإشعار',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Message body card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      notif.message,
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppTheme.textPrimary,
                        height: 1.8,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),

                  const SizedBox(height: 36),

                  // Return button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => Get.back(),
                      icon: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      label: const Text('العودة إلى الإشعارات', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: color,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Animated hero background ────────────────────────────────────────────────
class _HeroBackground extends StatelessWidget {
  const _HeroBackground({required this.color, required this.icon});

  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [color, color.withValues(alpha: 0.75)],
        ),
      ),
      child: Stack(
        children: [
          // decorative circles
          Positioned(
            top: -30, left: -30,
            child: Container(
              width: 140, height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),
          Positioned(
            bottom: -20, right: -20,
            child: Container(
              width: 100, height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),
          // centre icon
          Center(
            child: Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.15),
              ),
              child: Icon(icon, size: 40, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
