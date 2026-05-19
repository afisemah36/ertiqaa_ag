import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/utils/hijri_date_converter.dart';
import '../../../../core/utils/session_navigation_helper.dart';
import '../../../progress/domain/entities/progress_entities.dart';
import '../controllers/dashboard_controller.dart';

/// Calendar Page - Interactive calendar showing scheduled sessions
class CalendarPage extends GetView<DashboardController> {
  const CalendarPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.calendar),
        centerTitle: true,
        leadingWidth: 70,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Image.asset(
            'assets/images/logo.png',
            height: 30,
            fit: BoxFit.contain,
          ),
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        return Column(
          children: [
            _buildCalendar(),
            const Divider(height: 1),
            Expanded(child: _buildSessionsForSelectedDate()),
          ],
        );
      }),
    );
  }

  // Helper to check if session type is a test
  bool _isTestType(String type) {
    return type == 'exercise' || type == 'quiz' || type == 'session_quiz' ||
           type == 'phase_test' || type == 'level_test' || type == 'final_test' || type == 'lesson_test';
  }
  
  // Get session circle color based on date and validation status
  Color _getSessionCircleColor(Session session, DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final sessionDate = DateTime(day.year, day.month, day.day);
    
    // Check if session is completed first (regardless of date)
    // Check both status AND isCompleted to handle all cases
    if (session.status == SessionStatus.completed || session.isCompleted) {
      return AppTheme.success; // Completed - Green
    }
    
    // Check if it's today's session
    if (sessionDate.isAtSameMomentAs(today)) {
      return Colors.amber.shade600; // Today's session - Amber/Orange for emphasis
    }
    
    if (sessionDate.isAfter(today)) {
      return AppTheme.primaryColor; // Future session - Blue
    } else {
      return Colors.red.shade400; // Past session not completed - Red
    }
  }
  
  // Get test dot color based on date and validation status
  Color _getTestDotColor(Session test, DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final testDate = DateTime(day.year, day.month, day.day);
    
    if (testDate.isAfter(today)) {
      return AppTheme.primaryColor; // Future - Blue
    } else {
      if (test.quizPassed) {
        return AppTheme.success; // Validated - Green
      } else {
        return Colors.red.shade400; // Not validated - Red
      }
    }
  }

  Widget _buildCalendar() {
    return Obx(() => TableCalendar<Session>(
          firstDay: DateTime.utc(2024, 1, 1),
          lastDay: DateTime.utc(2030, 12, 31),
          focusedDay: controller.focusedCalendarDay.value,
          selectedDayPredicate: (day) =>
              isSameDay(controller.selectedCalendarDay.value, day),
          onDaySelected: (selectedDay, focusedDay) {
            controller.selectCalendarDay(selectedDay, focusedDay);
          },
          eventLoader: (day) => controller.getSessionsForDay(day),
          calendarBuilders: CalendarBuilders(
            // Custom header title with Western numerals and Arabic month
            headerTitleBuilder: (context, day) {
              final monthName = HijriDate.gregorianMonthNamesArabic[day.month - 1];
              return Center(
                child: Text(
                  '$monthName ${day.year}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              );
            },
            // Default day cell - show modern gradient circle if has sessions
            defaultBuilder: (context, day, focusedDay) {
              final sessions = controller.getSessionsForDay(day);
              // Filter to only non-test sessions for background circle
              final regularSessions = sessions.where((s) => !_isTestType(s.type)).toList();
              
              if (regularSessions.isNotEmpty) {
                final color = _getSessionCircleColor(regularSessions.first, day);
                return Container(
                  margin: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        color.withValues(alpha: 0.15),
                        color.withValues(alpha: 0.35),
                      ],
                      center: Alignment.center,
                      radius: 0.8,
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(color: color, width: 2.5),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.4),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      '${day.day}',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                );
              }
              
              return Center(
                child: Text(
                  '${day.day}',
                  style: TextStyle(
                    color: day.weekday == DateTime.friday || day.weekday == DateTime.saturday
                        ? Colors.red.shade400
                        : Colors.grey.shade700,
                    fontSize: 14,
                  ),
                ),
              );
            },
            // Today cell with modern glow effect
            todayBuilder: (context, day, focusedDay) {
              final sessions = controller.getSessionsForDay(day);
              final regularSessions = sessions.where((s) => !_isTestType(s.type)).toList();
              final hasSession = regularSessions.isNotEmpty;
              final sessionColor = hasSession ? _getSessionCircleColor(regularSessions.first, day) : AppTheme.primaryColor;
              
              return Container(
                margin: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: hasSession 
                      ? [sessionColor.withValues(alpha: 0.2), sessionColor.withValues(alpha: 0.5)]
                      : [AppTheme.primaryColor.withValues(alpha: 0.15), AppTheme.primaryColor.withValues(alpha: 0.35)],
                    center: Alignment.center,
                    radius: 0.9,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: hasSession ? sessionColor : AppTheme.primaryColor,
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (hasSession ? sessionColor : AppTheme.primaryColor).withValues(alpha: 0.5),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    '${day.day}',
                    style: TextStyle(
                      color: hasSession ? sessionColor : AppTheme.primaryColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
              );
            },
            // Selected day cell with elegant solid effect
            selectedBuilder: (context, day, focusedDay) {
              return Container(
                margin: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primaryColor,
                      AppTheme.primaryColor.withValues(alpha: 0.8),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryColor.withValues(alpha: 0.5),
                      blurRadius: 10,
                      spreadRadius: 2,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    '${day.day}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
              );
            },
            // Outside days (previous/next month)
            outsideBuilder: (context, day, focusedDay) {
              return Center(
                child: Text(
                  '${day.day}',
                  style: TextStyle(
                    color: Colors.grey.shade300,
                    fontSize: 13,
                  ),
                ),
              );
            },
            // Test dots markers with glow
            markerBuilder: (context, day, events) {
              if (events.isEmpty) return null;
              
              final sessions = controller.getSessionsForDay(day);
              // Get only test-type sessions for dots
              final tests = sessions.where((s) => _isTestType(s.type)).toList();
              if (tests.isEmpty) return null;
              
              return Positioned(
                bottom: 1,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: tests.take(3).map((test) {
                    final color = _getTestDotColor(test, day);
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1.5),
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            colors: [
                              color.withValues(alpha: 0.8),
                              color,
                            ],
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: color.withValues(alpha: 0.6),
                              blurRadius: 4,
                              spreadRadius: 0.5,
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              );
            },
          ),
          calendarStyle: CalendarStyle(
            markersMaxCount: 3,
            outsideDaysVisible: false,
          ),
          headerStyle: HeaderStyle(
            formatButtonVisible: false,
            titleCentered: true,
            leftChevronIcon: Icon(Icons.chevron_left, color: AppTheme.primaryColor),
            rightChevronIcon: Icon(Icons.chevron_right, color: AppTheme.primaryColor),
          ),
          calendarFormat: CalendarFormat.month,
          startingDayOfWeek: StartingDayOfWeek.saturday,
          locale: 'ar',
        ));
  }

  Widget _buildSessionsForSelectedDate() {
    return Obx(() {
      final sessions = controller.selectedDateSessions.toList();
      final selectedDate = controller.selectedCalendarDay.value;

      if (sessions.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.event_busy,
                size: 64,
                color: Colors.grey.shade300,
              ),
              const SizedBox(height: 16),
              Text(
                AppStrings.noSessionsOnDate,
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                HijriDateConverter.formatDualDate(selectedDate),
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Date header with dual format
          _buildDateHeader(selectedDate, sessions.length),
          // Sessions list
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: sessions.length,
              itemBuilder: (context, index) {
                final session = sessions[index];
                return _buildSessionCard(session);
              },
            ),
          ),
        ],
      );
    });
  }

  Widget _buildDateHeader(DateTime date, int sessionCount) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(Icons.calendar_today, color: AppTheme.primaryColor, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              HijriDateConverter.formatDualDate(date),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$sessionCount ${AppStrings.sessions}',
              style: TextStyle(
                color: AppTheme.primaryColor,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionCard(Session session) {
    IconData typeIcon;
    Color typeColor;

    // Determine icon based on session type
    switch (session.type) {
      case 'video':
        typeIcon = Icons.play_circle_outline;
        typeColor = AppTheme.primaryColor;
        break;
      case 'audio':
        typeIcon = Icons.headphones;
        typeColor = Colors.purple;
        break;
      case 'exercise':
        typeIcon = Icons.edit_note;
        typeColor = Colors.orange;
        break;
      case 'quiz':
      case 'session_quiz':
        typeIcon = Icons.quiz_outlined;
        typeColor = Colors.orange;
        break;
      case 'lesson_test':
        typeIcon = Icons.quiz;
        typeColor = Colors.teal;
        break;
      case 'phase_test':
        typeIcon = Icons.assignment;
        typeColor = Colors.deepOrange;
        break;
      case 'level_test':
        typeIcon = Icons.workspace_premium;
        typeColor = Colors.amber.shade700;
        break;
      case 'final_test':
        typeIcon = Icons.emoji_events;
        typeColor = Colors.green.shade700;
        break;
      case 'course':
      case 'pdf':
      case 'lesson':
      default:
        // Course/lesson icon for all standard sessions
        typeIcon = Icons.menu_book_rounded;
        typeColor = AppTheme.primaryColor;
        break;
    }

    // Override color based on session status
    if (session.status == SessionStatus.completed) {
      typeColor = AppTheme.success;
    } else if (session.status == SessionStatus.locked) {
      typeColor = Colors.grey;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => SessionNavigationHelper.navigateToSession(
          sessionId: session.id,
          sessionType: session.type,
        ),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: typeColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(typeIcon, color: typeColor),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (session.description != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        session.description!,
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 14, color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text(
                          '${session.durationMinutes} ${AppStrings.mins}',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 12),
                        if (session.isCompleted)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.success.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_circle, size: 12, color: AppTheme.success),
                                const SizedBox(width: 4),
                                Text(
                                  AppStrings.completed,
                                  style: TextStyle(
                                    color: AppTheme.success,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey.shade400),
            ],
          ),
        ),
      ),
    );
  }
}
