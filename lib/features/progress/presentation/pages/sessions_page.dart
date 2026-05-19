import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/arabic_number_utils.dart';
import '../../../../core/utils/hijri_date_converter.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../core/utils/responsive_layout.dart';
import '../controllers/progress_controller.dart';

class SessionsPage extends GetView<ProgressController> {
  const SessionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final formationId = Get.parameters['formationId'];
    
    // If no formation ID provided, show error state
    if (formationId == null || formationId.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text(AppStrings.courseContent)),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: ResponsiveHelper.iconSize(context, 64), color: Colors.grey.shade400),
              SizedBox(height: ResponsiveHelper.wp(context, 16)),
              Text(
                'لم يتم تحديد الدورة',
                style: TextStyle(fontSize: ResponsiveHelper.sp(context, 18), color: Colors.grey.shade600),
              ),
              SizedBox(height: ResponsiveHelper.wp(context, 8)),
              ElevatedButton(
                onPressed: () => Get.back(),
                child: const Text('العودة'),
              ),
            ],
          ),
        ),
      );
    }
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.loadSessions(formationId);
      controller.loadQuizzes(formationId);
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.courseContent,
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
          // Hide quiz button for 'individuals' (تعلم بنفسك) type — tests are inline in the plan
          if (controller.currentFormationType.value != 'individuals')
            IconButton(
              icon: Icon(Icons.quiz_outlined, size: ResponsiveHelper.iconSize(context, 24)),
              onPressed: () => _showQuizzesSheet(context),
            ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.sessions.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        return Column(
          children: [
            _buildProgressHeader(context),
            if (controller.lastSession.value != null) _buildResumeCard(context),
            Expanded(child: _buildSessionsList(context)),
          ],
        );
      }),
    );
  }

  Widget _buildProgressHeader(BuildContext context) {
    return Obx(() => Container(
      padding: ResponsiveHelper.scaledAllPadding(context, 20),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
      ),
      child: ResponsiveConstrainedBox(
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  AppStrings.yourProgress,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: ResponsiveHelper.sp(context, 18),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  padding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${controller.progressPercentage.toStringAsFixed(0)}%',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: ResponsiveHelper.sp(context, 16),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: ResponsiveHelper.wp(context, 16)),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: controller.progressPercentage / 100,
                minHeight: ResponsiveHelper.value<double>(context, phone: 12, tablet7: 14, tablet10: 16),
                backgroundColor: Colors.white.withOpacity(0.3),
                valueColor: const AlwaysStoppedAnimation(Colors.white),
              ),
            ),
            SizedBox(height: ResponsiveHelper.wp(context, 12)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _ProgressStat(
                  icon: Icons.check_circle,
                  value: controller.completedSteps.arabic,
                  label: AppStrings.completed,
                ),
                _ProgressStat(
                  icon: Icons.pending_outlined,
                  value: (controller.totalSteps - controller.completedSteps).arabic,
                  label: AppStrings.remaining,
                ),
                _ProgressStat(
                  icon: Icons.access_time,
                  value: controller.sessions.fold<int>(0, (sum, s) => sum + s.durationMinutes).arabic,
                  label: AppStrings.totalMinutes,
                ),
              ],
            ),
          ],
        ),
      ),
    ));
  }

  Widget _buildResumeCard(BuildContext context) {
    return Obx(() {
      final session = controller.lastSession.value;
      if (session == null) return const SizedBox.shrink();
      
      return ResponsiveConstrainedBox(
        child: Container(
          margin: ResponsiveHelper.scaledAllPadding(context, 16),
          padding: ResponsiveHelper.scaledAllPadding(context, 16),
          decoration: BoxDecoration(
            color: AppTheme.secondaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.secondaryColor.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(ResponsiveHelper.wp(context, 12)),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.play_arrow, color: Colors.white, size: ResponsiveHelper.iconSize(context, 24)),
              ),
              SizedBox(width: ResponsiveHelper.wp(context, 16)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'استئناف',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: ResponsiveHelper.sp(context, 16),
                      ),
                    ),
                    Text(
                      session.title,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: ResponsiveHelper.sp(context, 14),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: controller.resumeLastSession,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.secondaryColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  'متابعة',
                  style: TextStyle(color: Colors.white, fontSize: ResponsiveHelper.sp(context, 14)),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildSessionsList(BuildContext context) {
    final columns = ResponsiveHelper.gridColumns(context);

    return Obx(() => columns > 1
        ? GridView.builder(
            padding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 16),
            itemCount: controller.sessions.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: ResponsiveHelper.wp(context, 12),
              crossAxisSpacing: ResponsiveHelper.wp(context, 12),
              childAspectRatio: ResponsiveHelper.value<double>(context, phone: 1.0, tablet7: 2.8, tablet10: 3.0),
            ),
            itemBuilder: (context, index) {
              final session = controller.sessions[index];
              return _SessionCard(
                session: session,
                index: index + 1,
                onTap: () => controller.openSession(session.id, formationId: controller.currentFormationId.value.isNotEmpty ? controller.currentFormationId.value : null),
              );
            },
          )
        : ListView.builder(
            padding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 16),
            itemCount: controller.sessions.length,
            itemBuilder: (context, index) {
              final session = controller.sessions[index];
              return _SessionCard(
                session: session,
                index: index + 1,
                onTap: () => controller.openSession(session.id, formationId: controller.currentFormationId.value.isNotEmpty ? controller.currentFormationId.value : null),
              );
            },
          ));
  }

  void _showQuizzesSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: ResponsiveHelper.scaledAllPadding(context, 16),
              child: Text(
                'الاختبارات والامتحانات',
                style: TextStyle(fontSize: ResponsiveHelper.sp(context, 20), fontWeight: FontWeight.bold),
              ),
            ),
            Expanded(
              child: Obx(() => ListView.builder(
                controller: scrollController,
                padding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 16),
                itemCount: controller.quizzes.length,
                itemBuilder: (context, index) {
                  final quiz = controller.quizzes[index];
                  return _QuizCard(
                    quiz: quiz,
                    onStart: () {
                      Get.back();
                      controller.startQuiz(quiz.id);
                    },
                  );
                },
              )),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _ProgressStat({required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: ResponsiveHelper.iconSize(context, 20)),
        SizedBox(height: ResponsiveHelper.wp(context, 4)),
        Text(value, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: ResponsiveHelper.sp(context, 18))),
        Text(label, style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: ResponsiveHelper.sp(context, 12))),
      ],
    );
  }
}

class _SessionCard extends StatelessWidget {
  final dynamic session;
  final int index;
  final VoidCallback onTap;

  const _SessionCard({required this.session, required this.index, required this.onTap});

  IconData get _icon {
    switch (session.type) {
      case 'video': return Icons.play_circle_filled;
      case 'pdf': return Icons.picture_as_pdf;
      case 'exercise': return Icons.edit_note;
      default: return Icons.article;
    }
  }

  Color get _iconColor {
    switch (session.type) {
      case 'video': return AppTheme.primaryColor;
      case 'pdf': return Colors.red;
      case 'exercise': return Colors.orange;
      default: return AppTheme.primaryColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: ResponsiveHelper.wp(context, 12)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: ListTile(
        contentPadding: ResponsiveHelper.scaledAllPadding(context, 12),
        leading: Stack(
          children: [
            Container(
              width: ResponsiveHelper.value<double>(context, phone: 50, tablet7: 56, tablet10: 60),
              height: ResponsiveHelper.value<double>(context, phone: 50, tablet7: 56, tablet10: 60),
              decoration: BoxDecoration(
                color: _iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(_icon, color: _iconColor, size: ResponsiveHelper.iconSize(context, 24)),
            ),
            if (session.isCompleted)
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: Icon(Icons.check_circle, color: AppTheme.success, size: ResponsiveHelper.iconSize(context, 18)),
                ),
              ),
          ],
        ),
        title: Text(
          session.title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: ResponsiveHelper.sp(context, 15),
            decoration: session.isCompleted ? TextDecoration.lineThrough : null,
            color: session.isCompleted ? Colors.grey : null,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (session.scheduledDate != null)
              Padding(
                padding: EdgeInsets.only(bottom: ResponsiveHelper.wp(context, 4)),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today, size: ResponsiveHelper.iconSize(context, 13), color: Colors.blue.shade400),
                    SizedBox(width: ResponsiveHelper.wp(context, 4)),
                    Text(
                      HijriDateConverter.formatDualDateWithDay(session.scheduledDate!),
                      style: TextStyle(
                        fontSize: ResponsiveHelper.sp(context, 12),
                        color: Colors.blue.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              children: [
                Icon(Icons.access_time, size: ResponsiveHelper.iconSize(context, 14), color: Colors.grey.shade500),
                SizedBox(width: ResponsiveHelper.wp(context, 4)),
                Text(
                  '${session.durationMinutes.arabic} دقيقة',
                  style: TextStyle(fontSize: ResponsiveHelper.sp(context, 13)),
                ),
                SizedBox(width: ResponsiveHelper.wp(context, 12)),
                Container(
                  padding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: _iconColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    session.type.toUpperCase(),
                    style: TextStyle(fontSize: ResponsiveHelper.sp(context, 10), color: _iconColor, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: Icon(
          session.isCompleted ? Icons.replay : Icons.arrow_forward_ios,
          size: ResponsiveHelper.iconSize(context, 18),
          color: Colors.grey.shade400,
        ),
        onTap: onTap,
      ),
    );
  }
}

class _QuizCard extends StatelessWidget {
  final dynamic quiz;
  final VoidCallback onStart;

  const _QuizCard({required this.quiz, required this.onStart});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: ResponsiveHelper.wp(context, 16)),
      padding: ResponsiveHelper.scaledAllPadding(context, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: quiz.isCompleted ? AppTheme.success.withOpacity(0.3) : Colors.grey.shade200),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(ResponsiveHelper.wp(context, 10)),
                decoration: BoxDecoration(
                  color: quiz.isCompleted ? AppTheme.success.withOpacity(0.1) : AppTheme.warning.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  quiz.isCompleted ? Icons.check_circle : Icons.quiz,
                  color: quiz.isCompleted ? AppTheme.success : AppTheme.warning,
                  size: ResponsiveHelper.iconSize(context, 24),
                ),
              ),
              SizedBox(width: ResponsiveHelper.wp(context, 12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(quiz.title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: ResponsiveHelper.sp(context, 16))),
                    if (quiz.description != null)
                      Text(quiz.description!, style: TextStyle(color: Colors.grey.shade600, fontSize: ResponsiveHelper.sp(context, 13))),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: ResponsiveHelper.wp(context, 16)),
          Row(
            children: [
              _QuizInfo(icon: Icons.help_outline, label: '${quiz.questionCount.toString().toArabicNumbers} سؤال'),
              SizedBox(width: ResponsiveHelper.wp(context, 16)),
              _QuizInfo(icon: Icons.timer_outlined, label: '${quiz.timeMinutes.toString().toArabicNumbers} دقيقة'),
              SizedBox(width: ResponsiveHelper.wp(context, 16)),
              _QuizInfo(icon: Icons.percent, label: '${quiz.passingScore.toInt().arabic}% مطلوب'),
            ],
          ),
          if (quiz.isCompleted && quiz.lastScore != null) ...[
            SizedBox(height: ResponsiveHelper.wp(context, 12)),
            Container(
              padding: ResponsiveHelper.scaledAllPadding(context, 12),
              decoration: BoxDecoration(
                color: quiz.lastScore! >= quiz.passingScore ? AppTheme.success.withOpacity(0.1) : AppTheme.error.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    quiz.lastScore! >= quiz.passingScore ? Icons.emoji_events : Icons.refresh,
                    color: quiz.lastScore! >= quiz.passingScore ? AppTheme.success : AppTheme.error,
                    size: ResponsiveHelper.iconSize(context, 24),
                  ),
                  SizedBox(width: ResponsiveHelper.wp(context, 8)),
                  Text(
                    'النتيجة: ${quiz.lastScore!.toStringAsFixed(0).toArabicNumbers}%',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: ResponsiveHelper.sp(context, 14),
                      color: quiz.lastScore! >= quiz.passingScore ? AppTheme.success : AppTheme.error,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    quiz.lastScore! >= quiz.passingScore ? 'ناجح!' : 'راسب',
                    style: TextStyle(
                      fontSize: ResponsiveHelper.sp(context, 14),
                      color: quiz.lastScore! >= quiz.passingScore ? AppTheme.success : AppTheme.error,
                    ),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: ResponsiveHelper.wp(context, 16)),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onStart,
              style: ElevatedButton.styleFrom(
                backgroundColor: quiz.isCompleted ? AppTheme.secondaryColor : AppTheme.primaryColor,
                padding: ResponsiveHelper.scaledSymmetricPadding(context, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(
                quiz.isCompleted ? 'إعادة الاختبار' : 'ابدأ',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: ResponsiveHelper.sp(context, 15)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizInfo extends StatelessWidget {
  final IconData icon;
  final String label;

  const _QuizInfo({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: ResponsiveHelper.iconSize(context, 16), color: Colors.grey.shade600),
        SizedBox(width: ResponsiveHelper.wp(context, 4)),
        Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: ResponsiveHelper.sp(context, 13))),
      ],
    );
  }
}
