import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../controllers/progress_controller.dart';
import '../../domain/entities/course.dart';

/// Today's Course Page - Shows current session with materials
class TodaysCoursePage extends GetView<ProgressController> {
  const TodaysCoursePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Obx(() {
        final session = controller.currentSession.value ?? controller.todaySession.value;
        
        if (session == null) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.event_busy, size: 80, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'لا توجد مقرر متاح',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          );
        }

        return CustomScrollView(
          slivers: [
            _buildAppBar(session),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSessionHeader(session),
                    const SizedBox(height: 24),
                    _buildSessionDescription(session),
                    const SizedBox(height: 24),
                    _buildMaterialsSection(),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
      bottomSheet: _buildBottomBar(),
    );
  }

  Widget _buildAppBar(session) {
    final course = controller.getCourseForSession(session);
    
    return SliverAppBar(
      expandedHeight: 180,
      pinned: true,
      actions: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Image.asset(
            'assets/images/logo.png',
            height: 30,
            fit: BoxFit.contain,
          ),
        ),
      ],
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
            ),
          ],
        ),
        child: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Get.back(),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppTheme.secondaryColor, AppTheme.primaryColor],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.today, color: Colors.white, size: 14),
                            SizedBox(width: 4),
                            Text(
                              'مقرر اليوم',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (course != null)
                    Text(
                      'الفصل ${course.orderIndex}: ${course.title}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    session.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSessionHeader(session) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _getSessionTypeWidget(session.type),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.access_time, size: 16, color: Colors.grey.shade600),
                    const SizedBox(width: 4),
                    Text(
                      '${session.durationMinutes} دقيقة',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      session.isCompleted ? Icons.check_circle : Icons.pending,
                      size: 16,
                      color: session.isCompleted ? AppTheme.success : Colors.orange,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      session.isCompleted ? 'مكتملة' : 'قيد التقدم',
                      style: TextStyle(
                        color: session.isCompleted ? AppTheme.success : Colors.orange,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (session.hasMaterials)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.attach_file, size: 14, color: AppTheme.primaryColor),
                  SizedBox(width: 4),
                  Text(
                    'موارد',
                    style: TextStyle(
                      color: AppTheme.primaryColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _getSessionTypeWidget(String type) {
    IconData icon;
    Color color;
    String label;
    
    switch (type) {
      case 'video':
        icon = Icons.play_circle_filled;
        color = AppTheme.primaryColor;
        label = 'فيديو';
        break;
      case 'pdf':
        icon = Icons.picture_as_pdf;
        color = Colors.red;
        label = 'مستند';
        break;
      case 'audio':
        icon = Icons.audiotrack;
        color = Colors.purple;
        label = 'صوتي';
        break;
      default:
        icon = Icons.edit_note;
        color = Colors.orange;
        label = 'تمرين';
    }
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionDescription(session) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'الوصف',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          session.description ?? session.content ?? 'لا يوجد وصف متاح.',
          style: TextStyle(
            color: Colors.grey.shade700,
            height: 1.6,
          ),
        ),
      ],
    );
  }

  Widget _buildMaterialsSection() {
    return Obx(() {
      final materials = controller.currentSessionMaterials;
      
      if (materials.isEmpty) {
        return const SizedBox.shrink();
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'موارد التعلم',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          // PDF Section
          if (controller.pdfMaterials.isNotEmpty) ...[
            _MaterialSectionHeader(
              icon: Icons.picture_as_pdf,
              title: 'مستندات PDF',
              count: controller.pdfMaterials.length,
              color: Colors.red,
            ),
            const SizedBox(height: 12),
            ...controller.pdfMaterials.map((m) => _MaterialCard(material: m)),
            const SizedBox(height: 20),
          ],
          
          // Video Section
          if (controller.videoMaterials.isNotEmpty) ...[
            _MaterialSectionHeader(
              icon: Icons.play_circle_filled,
              title: 'فيديوهات',
              count: controller.videoMaterials.length,
              color: AppTheme.primaryColor,
            ),
            const SizedBox(height: 12),
            ...controller.videoMaterials.map((m) => _MaterialCard(material: m)),
            const SizedBox(height: 20),
          ],
          
          // Audio Section
          if (controller.audioMaterials.isNotEmpty) ...[
            _MaterialSectionHeader(
              icon: Icons.audiotrack,
              title: 'صوتيات',
              count: controller.audioMaterials.length,
              color: Colors.purple,
            ),
            const SizedBox(height: 12),
            ...controller.audioMaterials.map((m) => _MaterialCard(material: m)),
          ],
        ],
      );
    });
  }

  Widget _buildBottomBar() {
    return Obx(() {
      final session = controller.currentSession.value ?? controller.todaySession.value;
      if (session == null) return const SizedBox.shrink();

      // Déterminer l'action du bouton via les 2 tests :
      // TEST 1 : quiz envoyé (quizSubmitted)
      // TEST 2 : séance complète (seanceCompleted / isCompleted)
      // isFullyValidated = TEST1 ET TEST2 (avec quiz) OU TEST2 seul (sans quiz)
      final bool fullyValidated = session.isFullyValidated;
      final bool hasQuiz = session.hasQuiz;
      // Quiz requis si séance a un quiz ET TEST 1 échoue (quiz pas encore envoyé)
      final bool quizNotSent = hasQuiz && !session.quizSubmitted;

      // Libellé et icône
      IconData icon;
      String label;
      Color color;
      VoidCallback? onPressed;

      if (fullyValidated) {
        // Les 2 tests sont vrais → séance validée
        icon = Icons.check_circle;
        label = 'تم إكمال المقرر ✓';
        color = Colors.grey;
        onPressed = null;
      } else if (quizNotSent) {
        // Séance avec quiz non encore envoyé (TEST 1 échoue) → aller au quiz
        icon = Icons.quiz;
        label = 'الذهاب للاختبار';
        color = Colors.orange.shade700;
        onPressed = () {
          Get.toNamed(
            AppRoutes.randomQuiz
                .replaceFirst(':type', 'seance')
                .replaceFirst(':id', session.id),
          );
        };
      } else {
        // Séance sans quiz → validation manuelle
        icon = Icons.check;
        label = 'تحديد كمكتملة';
        color = AppTheme.success;
        onPressed = () => controller.markSessionComplete(
              session.id,
              formationId: controller.currentFormationId.value.isNotEmpty
                  ? controller.currentFormationId.value
                  : null,
            );
      }

      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onPressed,
              icon: Icon(icon),
              label: Text(label),
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _MaterialSectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final int count;
  final Color color;

  const _MaterialSectionHeader({
    required this.icon,
    required this.title,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}

class _MaterialCard extends StatelessWidget {
  final SessionMaterial material;

  const _MaterialCard({required this.material});

  IconData get _icon {
    switch (material.type) {
      case 'video':
        return Icons.play_circle_outline;
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'audio':
        return Icons.headphones;
      default:
        return Icons.attach_file;
    }
  }

  Color get _color {
    switch (material.type) {
      case 'video':
        return AppTheme.primaryColor;
      case 'pdf':
        return Colors.red;
      case 'audio':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: _color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(_icon, color: _color),
        ),
        title: Text(
          material.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Row(
          children: [
            if (material.durationSeconds != null) ...[
              Icon(Icons.access_time, size: 12, color: Colors.grey.shade600),
              const SizedBox(width: 4),
              Text(
                material.formattedDuration,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
              const SizedBox(width: 12),
            ],
            if (material.fileSize != null) ...[
              Icon(Icons.storage, size: 12, color: Colors.grey.shade600),
              const SizedBox(width: 4),
              Text(
                material.formattedFileSize,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
            ],
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (material.isDownloaded)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppTheme.success.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: AppTheme.success, size: 16),
              ),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey.shade400),
          ],
        ),
        onTap: () {
          // Handle material open
          Get.snackbar(
            'فتح',
            'جاري فتح: ${material.title}',
            backgroundColor: _color.withOpacity(0.1),
            colorText: _color,
          );
        },
      ),
    );
  }
}
