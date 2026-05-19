import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/utils/hijri_date_converter.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../progress/domain/entities/progress_entities.dart';
import '../../../progress/presentation/controllers/progress_controller.dart';
import '../controllers/formations_controller.dart';

/// Calendar event representing sessions, tests, and other events
class CalendarEvent {
  final String id;
  final String formationId;
  final DateTime date;
  final String eventType; // session, phase_test, level_test, final_exam, holiday, review, lesson_test
  final String? seanceId;
  final String? lessonId;
  final String? phaseId;
  final String? levelId;
  final String title;
  final String? description;
  final bool isCompleted;

  CalendarEvent({
    required this.id,
    required this.formationId,
    required this.date,
    required this.eventType,
    this.seanceId,
    this.lessonId,
    this.phaseId,
    this.levelId,
    required this.title,
    this.description,
    this.isCompleted = false,
  });

  factory CalendarEvent.fromJson(Map<String, dynamic> json) {
    DateTime date;
    try {
      date = DateTime.parse(json['date'] ?? DateTime.now().toIso8601String());
    } catch (e) {
      date = DateTime.now();
    }
    
    return CalendarEvent(
      id: json['id']?.toString() ?? '',
      formationId: json['formation_id']?.toString() ?? '',
      date: date,
      eventType: json['event_type']?.toString() ?? 'session',
      seanceId: json['seance_id']?.toString(),
      lessonId: json['lesson_id']?.toString(),
      phaseId: json['phase_id']?.toString(),
      levelId: json['level_id']?.toString(),
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      isCompleted: json['is_completed'] == true || json['is_completed'] == 1,
    );
  }

  bool get isTest => eventType == 'phase_test' || eventType == 'level_test' || eventType == 'final_exam' || eventType == 'lesson_test';
  bool get isSession => eventType == 'session';
  bool get isHoliday => eventType == 'holiday' || eventType == 'review';
}

/// Formation Calendar Page - Monthly calendar showing course and test days
class FormationCalendarPage extends StatefulWidget {
  const FormationCalendarPage({super.key});

  @override
  State<FormationCalendarPage> createState() => _FormationCalendarPageState();
}

class _FormationCalendarPageState extends State<FormationCalendarPage> {
  late final ProgressController progressController;
  late final FormationsController formationsController;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  
  // Sessions with virtual dates computed from order_index
  List<Session> _sessionsWithDates = [];
  
  // Calendar events (from API: sessions, tests, holidays, reviews)
  List<CalendarEvent> _calendarEvents = [];
  bool _isLoadingEvents = false;
  
  @override
  void initState() {
    super.initState();
    progressController = Get.find<ProgressController>();
    formationsController = Get.find<FormationsController>();
    _selectedDay = DateTime.now();
    
    final formationId = Get.parameters['id'] ?? '';
    if (formationId.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        // Load sessions for details
        await progressController.loadSessions(formationId);
        // Load calendar events (including tests)
        await _loadCalendarEvents(formationId);
        _computeSessionDates();
      });
    }
  }
  
  /// Load calendar events from API
  Future<void> _loadCalendarEvents(String formationId) async {
    setState(() => _isLoadingEvents = true);
    try {
      final apiClient = ApiClient();
      final response = await apiClient.get(ApiEndpoints.formationCalendar(formationId));
      
      if (response.data != null && response.data['success'] == true) {
        final eventsData = response.data['data']?['events'] as List<dynamic>? ?? [];
        final loadedEvents = eventsData
            .map((e) => CalendarEvent.fromJson(e as Map<String, dynamic>))
            .toList();
        
        // CRITICAL: Set the events inside setState to trigger calendar rebuild
        setState(() {
          _calendarEvents = loadedEvents;
        });
      }
    } catch (e) {
      // Silent fail - calendar will show without test events
    } finally {
      setState(() => _isLoadingEvents = false);
    }
  }

  
  /// Compute virtual dates for sessions based on their order_index
  void _computeSessionDates() {
    final allSessions = progressController.sessions;
    final formation = formationsController.selectedFormation.value;
    
    // Use formation start date or today as base date
    DateTime baseDate = DateTime.now();
    if (formation?.startDate != null) {
      baseDate = formation!.startDate!;
    }
    
    // First, try to use dates from calendar events
    final sessionEventsMap = <String, DateTime>{};
    for (final event in _calendarEvents) {
      if (event.isSession && event.seanceId != null) {
        sessionEventsMap[event.seanceId!] = event.date;
      }
    }
    
    // Create sessions with dates from calendar or computed virtual dates
    _sessionsWithDates = allSessions.map((session) {
      // Use calendar date if available, otherwise use existing scheduledDate or compute from order_index
      final calendarDate = sessionEventsMap[session.id];
      final virtualDate = calendarDate ?? session.scheduledDate ?? 
          baseDate.add(Duration(days: session.orderIndex - 1));
      
      return session.copyWith(scheduledDate: virtualDate);
    }).toList();
    
    // Force UI update
    setState(() {});
  }

  List<Session> _getSessionsForDay(DateTime day) {
    return _sessionsWithDates.where((session) {
      if (session.scheduledDate == null) return false;
      return isSameDay(session.scheduledDate, day);
    }).toList();
  }
  
  /// Get calendar events (tests, reviews, holidays) for a specific day
  List<CalendarEvent> _getEventsForDay(DateTime day) {
    return _calendarEvents.where((event) {
      return isSameDay(event.date, day);
    }).toList();
  }
  

  /// Get all non-session events for a day (tests, review, holiday)
  List<CalendarEvent> _getNonSessionEventsForDay(DateTime day) {
    return _calendarEvents.where((event) {
      return isSameDay(event.date, day) && !event.isSession;
    }).toList();
  }
  
  /// Get color for any calendar event (test, review, holiday)
  Color _getCalendarEventColor(CalendarEvent event) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final eventDate = DateTime(event.date.year, event.date.month, event.date.day);
    
    // Holiday/rest days - gray
    if (event.eventType == 'holiday') {
      return Colors.grey.shade500;
    }
    
    // Review days - purple/violet
    if (event.eventType == 'review') {
      return Colors.purple.shade400;
    }
    
    // Completed tests are green
    if (event.isCompleted) {
      return AppTheme.success;
    }
    
    // Future events are blue (tests)
    if (eventDate.isAfter(today)) {
      return AppTheme.primaryColor;
    }
    
    // Today's events are amber
    if (eventDate.isAtSameMomentAs(today)) {
      return Colors.amber.shade600;
    }
    
    // Past incomplete tests are red
    return Colors.red.shade400;
  }
  
  /// Get color for a test event (legacy - for compatibility)
  Color _getTestEventColor(CalendarEvent test) {
    return _getCalendarEventColor(test);
  }
  
  bool _isTestType(String type) {
    return type == 'exercise' || type == 'quiz' || type == 'session_quiz' ||
           type == 'phase_test' || type == 'level_test' || type == 'final_test' || type == 'lesson_test';
  }
  
  /// Get session circle color based on date and validation status
  Color _getSessionCircleColor(Session session, DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final sessionDate = DateTime(day.year, day.month, day.day);
    
    // Check if session is completed first (regardless of date)
    // Check both status AND isCompleted to handle all cases
    if (session.status == SessionStatus.completed || session.isCompleted) {
      // Completed sessions - Light green
      return Colors.green.shade300;
    }
    
    // Check if it's today's session
    if (sessionDate.isAtSameMomentAs(today)) {
      // Today's session - Amber/Orange for emphasis
      return Colors.amber.shade600;
    }
    
    if (sessionDate.isAfter(today)) {
      // Future session - Blue
      return AppTheme.primaryColor;
    } else {
      // Past session not completed - Red
      return Colors.red.shade400;
    }
  }

  @override
  Widget build(BuildContext context) {
    final formation = formationsController.selectedFormation.value;
    final isPlanView = Get.currentRoute.endsWith('/plan');
    final isEnrolled = formation != null && formationsController.isEnrolledIn(formation.id);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(isPlanView ? 'خطة الدورة' : (formation?.title ?? AppStrings.schedule)),
        centerTitle: true,
      ),
      body: isPlanView 
        ? _buildPlanListView(isEnrolled)
        : Column(
            children: [
              // Calendar Legend
              _buildLegend(),
              const Divider(height: 1),
              // Calendar - using local state _sessionsWithDates
              _buildCalendar(),
              const Divider(height: 1),
              // Sessions for selected day
              Expanded(child: _buildSessionsList(isEnrolled)),
            ],
          ),
    );
  }

  Widget _buildPlanListView(bool isEnrolled) {
    // Combine sessions and events, sort by date
    final allEvents = <dynamic>[];
    allEvents.addAll(_sessionsWithDates);
    allEvents.addAll(_calendarEvents.where((e) => !e.isSession));
    
    allEvents.sort((a, b) {
      DateTime? dateA = (a is Session) ? a.scheduledDate : (a as CalendarEvent).date;
      DateTime? dateB = (b is Session) ? b.scheduledDate : (b as CalendarEvent).date;
      return (dateA ?? DateTime(2099)).compareTo(dateB ?? DateTime(2099));
    });

    if (allEvents.isEmpty && !_isLoadingEvents && !progressController.isLoading.value) {
      return const Center(child: Text('لا يوجد خطة متاحة لهذه الدورة'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: allEvents.length,
      itemBuilder: (context, index) {
        final item = allEvents[index];
        if (item is Session) {
          return _SessionCard(session: item, isEnrolled: isEnrolled, showDateInsteadOfDuration: true);
        } else {
          return _TestEventCard(event: item as CalendarEvent, color: _getCalendarEventColor(item), isEnrolled: isEnrolled);
        }
      },
    );
  }

  Widget _buildLegend() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white,
            Colors.grey.shade50,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Sessions row (first row)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ModernLegendItem(
                color: Colors.green.shade300,
                label: AppStrings.validatedSession,
                isCircle: true,
              ),
              _ModernLegendItem(
                color: Colors.amber.shade600,
                label: AppStrings.today,
                isCircle: true,
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Sessions row (second row)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ModernLegendItem(
                color: AppTheme.primaryColor,
                label: AppStrings.futureSession,
                isCircle: true,
              ),
              _ModernLegendItem(
                color: Colors.red.shade400,
                label: AppStrings.notValidatedSession,
                isCircle: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Tests row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ModernLegendItem(
                color: AppTheme.primaryColor,
                label: AppStrings.futureTest,
                isCircle: false,
              ),
              _ModernLegendItem(
                color: AppTheme.success,
                label: AppStrings.validatedTest,
                isCircle: false,
              ),
              _ModernLegendItem(
                color: Colors.red.shade400,
                label: AppStrings.failedTest,
                isCircle: false,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCalendar() {
    return TableCalendar<Session>(
      firstDay: DateTime.utc(2024, 1, 1),
      lastDay: DateTime.utc(2030, 12, 31),
      focusedDay: _focusedDay,
      selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
      onDaySelected: (selectedDay, focusedDay) {
        setState(() {
          _selectedDay = selectedDay;
          _focusedDay = focusedDay;
        });
      },
      eventLoader: _getSessionsForDay,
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
          final sessions = _getSessionsForDay(day);
          // Filter to only non-test sessions for background circle
          final regularSessions = sessions.where((s) => !_isTestType(s.type)).toList();
          
          if (regularSessions.isNotEmpty) {
            // Get the most significant session color
            final color = _getSessionCircleColor(regularSessions.first, day);
            // Use darker border for light-colored sessions (completed)
            final borderColor = color == Colors.green.shade300 ? Colors.green.shade500 : color;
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
                border: Border.all(
                  color: borderColor,
                  width: 2.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: borderColor.withValues(alpha: 0.4),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  '${day.day}',
                  style: TextStyle(
                    // Use darker text for light backgrounds (completed sessions)
                    color: color == Colors.green.shade300 ? Colors.green.shade800 : color,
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
          final sessions = _getSessionsForDay(day);
          final regularSessions = sessions.where((s) => !_isTestType(s.type)).toList();
          final hasSession = regularSessions.isNotEmpty;
          final sessionColor = hasSession ? _getSessionCircleColor(regularSessions.first, day) : AppTheme.primaryColor;
          // Use darker border for light-colored sessions
          final borderColor = hasSession && sessionColor == Colors.green.shade300 
              ? Colors.green.shade500 
              : sessionColor;
          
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
                color: hasSession ? borderColor : AppTheme.primaryColor,
                width: 3,
              ),
              boxShadow: [
                BoxShadow(
                  color: (hasSession ? borderColor : AppTheme.primaryColor).withValues(alpha: 0.5),
                  blurRadius: 12,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Center(
              child: Text(
                '${day.day}',
                style: TextStyle(
                  // Use darker text for light backgrounds
                  color: hasSession && sessionColor == Colors.green.shade300 
                      ? Colors.green.shade800 
                      : (hasSession ? sessionColor : AppTheme.primaryColor),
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
        markerBuilder: (context, day, events) {
          // Get ALL non-session events for the day (tests, review, holiday)
          final dayEvents = _getNonSessionEventsForDay(day);
          if (dayEvents.isEmpty) return null;
          
          // Build modern dots row for all event types with glow
          return Positioned(
            bottom: 1,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: dayEvents.take(3).map((event) {
                final color = _getCalendarEventColor(event);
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
    );
  }

  Widget _buildSessionsList(bool isEnrolled) {
    final sessions = _selectedDay != null 
        ? _getSessionsForDay(_selectedDay!) 
        : <Session>[];
    
    // Get calendar events for the selected day (tests, reviews, holidays)
    final dayEvents = _selectedDay != null 
        ? _getEventsForDay(_selectedDay!) 
        : <CalendarEvent>[];
    
    // Filter to show non-session events (tests, reviews)
    final nonSessionEvents = dayEvents.where((e) => !e.isSession).toList();
    
    final totalItems = sessions.length + nonSessionEvents.length;
    
    if (totalItems == 0) {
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
            if (_selectedDay != null) ...[
              const SizedBox(height: 8),
              Text(
                HijriDateConverter.formatDualDateWithDay(_selectedDay!),
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 14,
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Date header
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.calendar_today, color: AppTheme.primaryColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  HijriDateConverter.formatDualDate(_selectedDay!),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$totalItems ${AppStrings.sessions}',
                  style: TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
        // Sessions and events list
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              // First, show test events
              ...nonSessionEvents.map((event) => _TestEventCard(
                event: event,
                color: _getTestEventColor(event),
                isEnrolled: isEnrolled,
              )),
              // Then show sessions
              ...sessions.map((session) => _SessionCard(session: session, isEnrolled: isEnrolled)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Card widget for displaying test events (phase_test, level_test, final_exam)
class _TestEventCard extends StatelessWidget {
  final CalendarEvent event;
  final Color color;
  final bool isEnrolled;

  const _TestEventCard({
    required this.event,
    required this.color,
    this.isEnrolled = true,
  });

  void _onTap(BuildContext context) {
    // Only navigate for test events, not for review/holiday
    if (event.eventType == 'review') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('هذا يوم مراجعة - لا يوجد اختبار'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    
    if (event.eventType == 'holiday') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('هذا يوم راحة'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    // Navigate to test quiz based on event type
    String testType;
    String testId;
    
    switch (event.eventType) {
      case 'lesson_test':
        testType = 'lesson_test';
        testId = event.lessonId ?? '';
        break;
      case 'phase_test':
        testType = 'phase_test';
        testId = event.phaseId ?? '';
        break;
      case 'level_test':
        testType = 'level_test';
        testId = event.levelId ?? '';
        break;
      case 'final_exam':
        testType = 'final_exam';
        testId = event.formationId;
        break;
      default:
        return;
    }
    
    if (testId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('خطأ: معرف الاختبار غير متوفر'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    
    // Navigate to random quiz page with test type and ID
    Get.toNamed('/random-quiz/$testType/$testId',
        parameters: {'formation_id': event.formationId});
  }

  @override
  Widget build(BuildContext context) {
    IconData typeIcon;
    String typeLabel;

    // Determine icon and label based on event type
    switch (event.eventType) {
      case 'lesson_test':
        typeIcon = Icons.quiz;
        typeLabel = 'اختبار الدرس';
        break;
      case 'phase_test':
        typeIcon = Icons.assignment;
        typeLabel = 'اختبار مرحلة';
        break;
      case 'level_test':
        typeIcon = Icons.workspace_premium;
        typeLabel = 'اختبار مستوى';
        break;
      case 'final_exam':
        typeIcon = Icons.emoji_events;
        typeLabel = 'الامتحان النهائي';
        break;
      case 'holiday':
        typeIcon = Icons.beach_access;
        typeLabel = 'يوم راحة';
        break;
      case 'review':
        typeIcon = Icons.menu_book;
        typeLabel = 'مراجعة';
        break;
      default:
        typeIcon = Icons.event;
        typeLabel = 'حدث';
        break;
    }

    // Determine if this event is clickable (only tests + must be enrolled)
    final bool isClickable = event.isTest && isEnrolled;

    return InkWell(
      onTap: isClickable ? () => _onTap(context) : null,
      borderRadius: BorderRadius.circular(12),
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color, width: 2),
                ),
                child: Icon(typeIcon, color: color),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(typeIcon, size: 12, color: color),
                              const SizedBox(width: 4),
                              Text(
                                typeLabel,
                                style: TextStyle(
                                  color: color,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (event.isCompleted) ...[
                          const SizedBox(width: 8),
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
                      ],
                    ),
                  ],
                ),
              ),
              // Add arrow icon for clickable tests
              if (isClickable) ...[
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: color,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ModernLegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final bool isCircle;

  const _ModernLegendItem({
    required this.color,
    required this.label,
    this.isCircle = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Modern legend indicator with gradient and glow
        Container(
          width: isCircle ? 16 : 8,
          height: isCircle ? 16 : 8,
          decoration: BoxDecoration(
            gradient: RadialGradient(
              colors: isCircle 
                ? [color.withValues(alpha: 0.3), color.withValues(alpha: 0.6)]
                : [color.withValues(alpha: 0.9), color],
              center: Alignment.center,
              radius: 0.8,
            ),
            shape: BoxShape.circle,
            border: isCircle ? Border.all(color: color, width: 2) : null,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.4),
                blurRadius: 4,
                spreadRadius: 0.5,
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade800,
          ),
        ),
      ],
    );
  }
}

class _SessionCard extends StatelessWidget {
  final Session session;
  final bool isEnrolled;
  final bool showDateInsteadOfDuration;

  const _SessionCard({
    required this.session,
    this.isEnrolled = true,
    this.showDateInsteadOfDuration = false,
  });

  @override
  Widget build(BuildContext context) {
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
        onTap: (isEnrolled && session.status != SessionStatus.locked) 
            ? () => _navigateToSession(session) 
            : null,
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
                        fontSize: 15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 14, color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text(
                          showDateInsteadOfDuration && session.scheduledDate != null
                              ? '${session.scheduledDate!.day}/${session.scheduledDate!.month}/${session.scheduledDate!.year}'
                              : '${session.durationMinutes} ${AppStrings.mins}',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                        if (session.isCompleted) ...[
                          const SizedBox(width: 12),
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
                      ],
                    ),
                  ],
                ),
              ),
              if (isEnrolled && session.status != SessionStatus.locked)
                Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey.shade400),
            ],
          ),
        ),
      ),
    );
  }

  /// Check if session type is a test/quiz type
  bool _isTestType(String type) {
    return type == 'exercise' || type == 'quiz' || type == 'session_quiz' ||
           type == 'phase_test' || type == 'level_test' || type == 'final_test' || type == 'lesson_test';
  }

  /// Navigate to appropriate page based on session type
  void _navigateToSession(Session session) {
    if (_isTestType(session.type)) {
      // Navigate to test introduction page
      Get.toNamed(AppRoutes.testIntro.replaceFirst(':id', session.id));
    } else {
      // Navigate to session detail page for courses
      Get.toNamed(AppRoutes.sessionDetail.replaceFirst(':id', session.id));
    }
  }
}
