import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/download_service.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/seance_pdf_service.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/course.dart';
import '../controllers/progress_controller.dart';
import '../../data/datasources/progress_remote_datasource.dart';

class SessionDetailPage extends StatefulWidget {
  const SessionDetailPage({super.key});

  @override
  State<SessionDetailPage> createState() => _SessionDetailPageState();
}

class _SessionDetailPageState extends State<SessionDetailPage> with WidgetsBindingObserver {
  final ProgressController controller = Get.find<ProgressController>();
  bool _isPdfCached = false;
  bool _isPreCaching = false;

  // Page-range PDF resolution (SeancePdfService)
  String? _resolvedPdfUrl;      // URL du PDF extrait (pages séance uniquement)
  bool _isResolvingPdf = false; // true pendant l'appel API d'extraction

  // Time tracking
  final Stopwatch _stopwatch = Stopwatch();
  String? _currentSessionId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initSession();
    _stopwatch.start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveTimeSpent();
    _stopwatch.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      // App going to background - save time spent
      _saveTimeSpent();
      _stopwatch.stop();
    } else if (state == AppLifecycleState.resumed) {
      // App coming back - resume timer
      _stopwatch.start();
    }
  }

  /// Save time spent to backend
  Future<void> _saveTimeSpent() async {
    final sessionId = _currentSessionId ?? controller.currentSession.value?.id;
    if (sessionId == null) return;

    final seconds = _stopwatch.elapsed.inSeconds;
    if (seconds < 5) return; // Don't save if less than 5 seconds

    try {
      final dataSource = ProgressRemoteDataSourceImpl();
      await dataSource.updateSessionProgress(sessionId, 0, timeSpent: seconds);
      debugPrint('⏱️ Saved time spent: ${seconds}s for session $sessionId');
      _stopwatch.reset(); // Reset after saving
    } catch (e) {
      debugPrint('⚠️ Failed to save time spent: $e');
    }
  }

  void _initSession() {
    final sessionId = Get.parameters['id'];
    final formationId = Get.parameters['formationId'];

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (sessionId != null && controller.currentSession.value?.id != sessionId) {
        await controller.openSession(sessionId, formationId: formationId);
      } else if (formationId != null) {
        await controller.loadFormationAndOpenTodaySession(formationId);
      } else if (controller.currentSession.value != null) {
        controller.loadSessionMaterials(controller.currentSession.value!.id);
      }

      // ── Résoudre l'URL PDF (extraction des pages séance si configuré) ──────
      await _resolvePdfForSession();

      // Pre-cache PDF in background after session loads
      _preCachePdf();
    });
  }

  /// Résout l'URL PDF définitive pour cette séance.
  /// Si start_page/end_page sont définis → appelle le serveur pour obtenir
  /// un PDF extrait contenant uniquement les pages de la séance.
  /// Sinon → utilise directement effectivePdfUrl (PDF complet).
  Future<void> _resolvePdfForSession() async {
    final session = controller.currentSession.value;

    // ── Log complet de la session ───────────────────────────────────────────
    debugPrint('╔══ [_resolvePdfForSession] ══════════════════════════════════');
    if (session == null) {
      debugPrint('╚══ session == null → abandon');
      return;
    }
    debugPrint('║  session.id         : ${session.id}');
    debugPrint('║  session.title      : ${session.title}');
    debugPrint('║  session.startPage  : ${session.startPage}');
    debugPrint('║  session.endPage    : ${session.endPage}');
    debugPrint('║  session.pdfUrl     : ${session.pdfUrl}');
    debugPrint('║  session.lessonPdfUrl: ${session.lessonPdfUrl}');
    debugPrint('║  session.effectivePdfUrl: ${session.effectivePdfUrl}');
    // ────────────────────────────────────────────────────────────────────────

    final startPage = session.startPage;
    final endPage   = session.endPage;

    // Pas de plage configurée → PDF complet, rien à faire
    if (startPage == null || endPage == null || startPage <= 0 || endPage < startPage) {
      debugPrint('╚══ ⚠️  Pas de plage valide → PDF complet utilisé');
      return;
    }

    debugPrint('║  → Résolution pages $startPage-$endPage ...');
    if (mounted) setState(() => _isResolvingPdf = true);

    try {
      final service = SeancePdfService();
      final result = await service.resolve(
        seanceId: session.id,
        startPage: startPage,
        endPage: endPage,
        extractedPdfUrl: session.extractedPdfUrl, // ← PDF pré-extrait (priorité 1, 0 appel réseau)
        fallbackUrl: session.effectivePdfUrl,
      );

      debugPrint('║  ← result : $result');
      if (result != null) {
        debugPrint('║  ← result.pdfUrl      : ${result.pdfUrl}');
        debugPrint('║  ← result.wasExtracted: ${result.wasExtracted}');
        debugPrint('║  ← result.totalPages  : ${result.totalPages}');
      }

      if (result != null && result.pdfUrl.isNotEmpty) {
        if (mounted) {
          setState(() {
            _resolvedPdfUrl = result.pdfUrl;
          });
        }
        debugPrint('╚══ ✅ _resolvedPdfUrl = $_resolvedPdfUrl');
      } else {
        debugPrint('╚══ ⚠️  result null ou pdfUrl vide → fallback PDF complet');
      }
    } catch (e, stack) {
      debugPrint('╚══ ❌ EXCEPTION: $e');
      debugPrint('   Stack: $stack');
    } finally {
      if (mounted) setState(() => _isResolvingPdf = false);
    }
  }


  /// Pre-download PDF in background for instant display
  Future<void> _preCachePdf() async {
    if (kIsWeb) return; // Skip on web

    final session = controller.currentSession.value;
    if (session == null) return;

    // Utiliser l'URL résolue (pages extraites) si disponible, sinon PDF complet
    final pdfUrl = _resolvedPdfUrl ?? session.effectivePdfUrl;
    if (pdfUrl == null || pdfUrl.isEmpty) return;

    try {
      setState(() => _isPreCaching = true);

      final appDocDir = await getApplicationDocumentsDirectory();
      final fileName = _generateFileName(pdfUrl);
      final filePath = '${appDocDir.path}/course_pdfs/$fileName';
      final file = File(filePath);

      // Check if already cached
      if (await file.exists() && await file.length() > 100) {
        final bytes = await file.openRead(0, 8).first;
        final header = String.fromCharCodes(bytes.take(5));
        if (header == '%PDF-') {
          debugPrint('📄 PDF already cached - ready for instant view');
          if (mounted) {
            setState(() {
              _isPdfCached = true;
              _isPreCaching = false;
            });
          }
          return;
        }
      }

      // Download in background
      debugPrint('📄 Pre-caching PDF: $pdfUrl');
      final saveDir = Directory('${appDocDir.path}/course_pdfs');
      if (!await saveDir.exists()) {
        await saveDir.create(recursive: true);
      }

      final dio = createSecureDio();
      await dio.download(
        pdfUrl,
        filePath,
        options: Options(
          headers: {'X-Student-ID': AuthService().studentId ?? ''},
        ),
      );

      debugPrint('📄 PDF pre-cached successfully');
      if (mounted) {
        setState(() {
          _isPdfCached = true;
          _isPreCaching = false;
        });
      }
    } catch (e) {
      debugPrint('📄 Pre-cache error (non-blocking): $e');
      if (mounted) {
        setState(() => _isPreCaching = false);
      }
    }
  }

  String _generateFileName(String url) {
    final uri = Uri.tryParse(url);
    if (uri != null && uri.pathSegments.isNotEmpty) {
      final lastSegment = uri.pathSegments.last;
      if (lastSegment.endsWith('.pdf')) {
        return lastSegment;
      }
    }
    return '${url.hashCode.abs()}.pdf';
  }

  /// Handle Mark Complete button press
  /// Checks if session has quiz and shows notification before proceeding
  Future<void> _handleMarkComplete(session) async {
    // Show loading
    Get.dialog(
      const Center(child: CircularProgressIndicator()),
      barrierDismissible: false,
    );

    // Load quiz questions for this session to check if quiz exists
    await controller.loadSessionQuestions(session.id);

    Get.back(); // Close loading

    final hasQuiz = controller.currentSessionQuestions.isNotEmpty;

    if (hasQuiz) {
      // Show alert about upcoming quiz questions
      final proceed = await Get.dialog<bool>(
        AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Column(
            children: [
              Icon(Icons.quiz, size: 50, color: AppTheme.primaryColor),
              const SizedBox(height: 12),
              const Text('تنبيه', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'ستظهر لك أسئلة للتحقق من فهمك للمقرر.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                '${controller.currentSessionQuestions.length} أسئلة',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () => Get.back(result: false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Get.back(result: true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
              ),
              child: const Text('متابعة', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );

      if (proceed == true) {
        // Navigate to quiz/exercises page
        Get.toNamed(AppRoutes.sessionExercises.replaceFirst(':sessionId', session.id));
      }
    } else {
      // No quiz, just mark session complete directly
      await controller.markSessionComplete(
        session.id,
        formationId: controller.currentFormationId.value.isNotEmpty
            ? controller.currentFormationId.value
            : null,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Obx(() => Text(controller.currentSession.value?.title ?? 'Session')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            // Back from lesson always returns to the formation program
            final formationId = controller.currentFormationId.value;
            if (formationId.isNotEmpty) {
              Get.offNamed(AppRoutes.myFormationDetails.replaceFirst(':id', formationId));
            } else {
              Get.back();
            }
          },
        ),
        actions: [
          // Show pre-cache status indicator
          if (_isPreCaching)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white54),
              ),
            ),
        ],
      ),
      body: Obx(() {
        final session = controller.currentSession.value;
        if (session == null) {
          return const Center(child: CircularProgressIndicator());
        }

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Main content based on session type (video/pdf/audio/exercise)
              _buildContent(session),
              // Only show inline video section if session type is NOT video
              // to avoid duplicate video display
              if (session.type != 'video') _buildInlineVideoSection(),
              _buildSessionInfo(session),
              // Show additional materials (excluding videos since they're in inline section)
              _buildPdfSection(),
              _buildAudioSection(),
              _buildExercisesButton(),
              // Bouton de validation de la séance — toujours visible en bas du contenu
              const Divider(height: 1, thickness: 1),
              _buildBottomSheet(),
              const SizedBox(height: 24),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildContent(session) {
    // For video type sessions, prioritize showing video player
    if (session.type == 'video' && session.videoUrl != null && session.videoUrl.isNotEmpty) {
      return _buildVideoPlayer(session);
    }

    // Afficher un indicateur pendant la résolution du PDF page-range
    if (_isResolvingPdf) {
      return Container(
        margin: const EdgeInsets.all(16),
        height: 200,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.grey.shade100,
        ),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text('جاري تحضير الدرس...', style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      );
    }

    // Utiliser l'URL résolue (pages extraites) si disponible,
    // sinon fallback sur effectivePdfUrl (PDF complet)
    final pdfUrl = _resolvedPdfUrl ?? session.effectivePdfUrl;
    if (pdfUrl != null && pdfUrl.isNotEmpty) {
      return _buildSessionPdfViewer(session, pdfUrl);
    }

    // Fallback: Check if we have PDF materials loaded
    final mainPdf = controller.mainPdfMaterial;
    if (mainPdf != null && mainPdf.url.isNotEmpty) {
      return _buildSessionPdfViewer(session, mainPdf.url);
    }

    // Otherwise, show content based on session type
    switch (session.type) {
      case 'video':
        return _buildVideoPlayer(session);
      case 'pdf':
        return _buildPdfViewer(session);
      case 'audio':
        return _buildAudioPlayer(session);
      case 'exercise':
        return _buildExercise(session);
      default:
      // If no specific type, try to show any available video
        if (controller.videoMaterials.isNotEmpty) {
          return _buildVideoPlayer(session);
        }
        return const SizedBox.shrink();
    }
  }


  /// Build session PDF viewer with preview thumbnail - Opens fullscreen on click
  Widget _buildSessionPdfViewer(session, String pdfUrl) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor, width: 2),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header with title and info
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.picture_as_pdf, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (session.startPage != null && session.endPage != null)
                        Text(
                          'الصفحات ${session.startPage} - ${session.endPage}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                    ],
                  ),
                ),
                if (_isPreCaching)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                else if (_isPdfCached)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.shade400,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check, color: Colors.white, size: 14),
                        SizedBox(width: 4),
                        Text('جاهز', style: TextStyle(color: Colors.white, fontSize: 11)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          // PDF Preview thumbnail - clickable
          GestureDetector(
            onTap: () => _openFullscreenPdf(pdfUrl, session.title),
            child: Container(
              height: 280,
              width: double.infinity,
              color: Colors.grey.shade100,
              child: Stack(
                children: [
                  // Inline PDF preview (first page)
                  if (_isPdfCached || kIsWeb)
                    AbsorbPointer(
                      absorbing: true, // Prevent interaction with preview
                      child: SfPdfViewer.network(
                        pdfUrl,
                        enableDoubleTapZooming: false,
                        canShowScrollHead: false,
                        canShowScrollStatus: false,
                        canShowPaginationDialog: false,
                        pageLayoutMode: PdfPageLayoutMode.single,
                        onDocumentLoadFailed: (details) {
                          debugPrint('PDF preview load failed: ${details.error}');
                        },
                      ),
                    )
                  else
                  // Loading placeholder when not cached
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.picture_as_pdf,
                            size: 60,
                            color: AppTheme.pdfColor.withValues(alpha: 0.5),
                          ),
                          const SizedBox(height: 12),
                          if (_isPreCaching)
                            Column(
                              children: [
                                const SizedBox(
                                  width: 30,
                                  height: 30,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'جاري تحميل المعاينة...',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            )
                          else
                            Text(
                              'اضغط للمعاينة',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 14,
                              ),
                            ),
                        ],
                      ),
                    ),
                  // Overlay to indicate clickable
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.7),
                          ],
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.fullscreen, color: Colors.white, size: 22),
                          SizedBox(width: 8),
                          Text(
                            'اضغط لفتح في الشاشة الكاملة',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Quick actions bar
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildQuickAction(
                  Icons.open_in_full,
                  'فتح الدرس',
                      () => _openFullscreenPdf(pdfUrl, session.title),
                  AppTheme.primaryColor,
                ),
                Container(width: 1, height: 30, color: Colors.grey.shade300),
                _buildQuickAction(
                  Icons.download,
                  'تحميل',
                      () => _downloadPdf(pdfUrl, session.title),
                  Colors.blue,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAction(IconData icon, String label, VoidCallback onTap, Color color) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _downloadPdf(String pdfUrl, String title) async {
    try {
      Get.snackbar(
        'جاري التحميل',
        'سيتم تحميل الملف...',
        backgroundColor: Colors.blue.shade100,
        colorText: Colors.blue.shade900,
      );

      final downloadService = DownloadService();
      final filePath = await downloadService.downloadFile(
        url: pdfUrl,
        fileName: '${title.replaceAll(RegExp(r'[^\w\s-]'), '')}.pdf',
        fileType: 'PDF',
      );

      if (filePath != null) {
        Get.snackbar(
          'تم التحميل ✓',
          'تم حفظ الملف بنجاح',
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900,
        );
      }
    } catch (e) {
      Get.snackbar(
        'خطأ',
        'فشل تحميل الملف',
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade900,
      );
    }
  }

  /// Open fullscreen PDF viewer (no page restriction - using pre-extracted PDF)
  void _openFullscreenPdf(String pdfUrl, String title) {
    Get.to(() => _FullscreenPdfPage(
      pdfUrl: pdfUrl,
      title: title,
    ));
  }

  Widget _buildVideoPlayer(session) {
    final videoUrl = session.videoUrl ?? '';
    // Extract YouTube thumbnail
    String? thumbnailUrl;
    if (videoUrl.contains('youtube.com') || videoUrl.contains('youtu.be')) {
      String? videoId;
      if (videoUrl.contains('youtube.com/watch')) {
        final uri = Uri.parse(videoUrl);
        videoId = uri.queryParameters['v'];
      } else if (videoUrl.contains('youtu.be/')) {
        videoId = videoUrl.split('youtu.be/').last.split('?').first;
      } else if (videoUrl.contains('youtube.com/embed/')) {
        videoId = videoUrl.split('embed/').last.split('?').first;
      }
      if (videoId != null && videoId.isNotEmpty) {
        thumbnailUrl = 'https://img.youtube.com/vi/$videoId/maxresdefault.jpg';
      }
    }

    return GestureDetector(
      onTap: () {
        if (videoUrl.isNotEmpty) {
          Get.toNamed(
            AppRoutes.videoPlayer,
            arguments: {
              'url': videoUrl,
              'title': session.title,
            },
          );
        }
      },
      child: Container(
        height: 220,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppTheme.textPrimary,
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Video thumbnail
            if (thumbnailUrl != null)
              Image.network(
                thumbnailUrl,
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  decoration: const BoxDecoration(gradient: AppTheme.videoGradient),
                  child: const Center(
                    child: Icon(Icons.video_library, size: 60, color: Colors.white54),
                  ),
                ),
              )
            else
              Container(
                decoration: const BoxDecoration(gradient: AppTheme.videoGradient),
              ),
            // Play button overlay
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.4),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.play_arrow, size: 50, color: Colors.white),
            ),
            // Bottom info bar
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Colors.black.withOpacity(0.8), Colors.transparent],
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.play_circle_outline, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'اضغط لتشغيل الفيديو',
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                    const Spacer(),
                    Text(
                      '${session.durationMinutes} د',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildInlineVideoSection() {
    return Obx(() {
      final videos = controller.videoMaterials;
      if (videos.isEmpty) return const SizedBox.shrink();

      final mainVideo = videos.first;

      return Container(
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppTheme.textPrimary.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.hardEdge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  Icon(Icons.play_circle_filled, color: AppTheme.primaryColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      mainVideo.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (mainVideo.formattedDuration.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        mainVideo.formattedDuration,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Container(
              height: 200,
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: AppTheme.videoGradient,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  GestureDetector(
                    onTap: () {
                      Get.toNamed(
                        AppRoutes.videoPlayer,
                        arguments: {
                          'url': mainVideo.url,
                          'title': mainVideo.title,
                        },
                      );
                    },
                    child: Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceColor.withOpacity(0.2),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.surfaceColor, width: 3),
                      ),
                      child: const Icon(
                        Icons.play_arrow,
                        color: AppTheme.surfaceColor,
                        size: 40,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: const BoxDecoration(
                        gradient: AppTheme.darkOverlayGradient,
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.play_arrow, color: AppTheme.surfaceColor, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: 0,
                                backgroundColor: AppTheme.surfaceColor.withOpacity(0.3),
                                valueColor: const AlwaysStoppedAnimation(AppTheme.surfaceColor),
                                minHeight: 4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            mainVideo.formattedDuration.isNotEmpty
                                ? mainVideo.formattedDuration
                                : '00:00',
                            style: const TextStyle(
                              color: AppTheme.surfaceColor,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildPdfViewer(session) {
    final mainPdf = controller.mainPdfMaterial;

    if (mainPdf == null) {
      return _buildPdfPlaceholder(session);
    }

    return Container(
      height: 500,
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
        boxShadow: [
          BoxShadow(
            color: AppTheme.textPrimary.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.pdfColor.withOpacity(0.1),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
            ),
            child: Row(
              children: [
                Icon(Icons.picture_as_pdf, color: AppTheme.pdfColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    mainPdf.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.pdfColor,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.pdfColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    AppStrings.primaryResource,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.pdfColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: CachedPdfViewer(
              pdfUrl: mainPdf.url,
              headers: {
                'X-Student-ID': AuthService().studentId ?? '',
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPdfPlaceholder(session) {
    return Container(
      height: 200,
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.inputFillColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.pdfColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.picture_as_pdf, size: 40, color: AppTheme.pdfColor),
          ),
          const SizedBox(height: 16),
          Text(
            session.title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'لا يوجد ملف PDF متاح',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildAudioPlayer(session) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        gradient: AppTheme.audioGradient,
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.glassWhite,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.shadowDark,
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: const Icon(Icons.headphones, size: 50, color: AppTheme.surfaceColor),
          ),
          const SizedBox(height: 24),
          Text(
            session.title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.surfaceColor),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            '${session.durationMinutes} ${AppStrings.mins}',
            style: TextStyle(color: AppTheme.surfaceColor.withOpacity(0.8)),
          ),
          const SizedBox(height: 24),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: 0,
              backgroundColor: AppTheme.surfaceColor.withOpacity(0.3),
              valueColor: const AlwaysStoppedAnimation(AppTheme.surfaceColor),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.replay_10, size: 32),
                color: AppTheme.surfaceColor,
              ),
              const SizedBox(width: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor.withOpacity(0.2),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.surfaceColor, width: 2),
                ),
                child: const Icon(Icons.play_arrow, size: 32, color: AppTheme.surfaceColor),
              ),
              const SizedBox(width: 20),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.forward_10, size: 32),
                color: AppTheme.surfaceColor,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExercise(session) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.exerciseColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.exerciseColor.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.exerciseColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.edit_note, color: AppTheme.surfaceColor, size: 28),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Text(
                  'تمرين عملي',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            session.content ?? session.description ?? 'تعليمات التمرين',
            style: const TextStyle(fontSize: 16, height: 1.6, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.timer_outlined, color: AppTheme.exerciseColor),
                const SizedBox(width: 12),
                Text(
                  'المدة المتوقعة: ${session.durationMinutes} ${AppStrings.mins}',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionInfo(session) {
    final course = controller.getCourseForSession(session);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (course != null)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'الوحدة ${course.orderIndex}: ${course.title}',
                style: const TextStyle(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
          Text(
            session.title,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _InfoChip(
                icon: Icons.access_time,
                label: '${session.durationMinutes} ${AppStrings.mins}',
              ),
              const SizedBox(width: 12),
              _InfoChip(
                icon: session.isCompleted ? Icons.check_circle : Icons.pending,
                label: session.isCompleted ? AppStrings.completed : 'جاري',
                color: session.isCompleted ? AppTheme.success : AppTheme.warning,
              ),
            ],
          ),
          if (session.description != null) ...[
            const SizedBox(height: 20),
            Text(
              session.description!,
              style: TextStyle(
                color: AppTheme.textSecondary,
                height: 1.6,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCourseVideoLinksSection() {
    return Obx(() {
      final videos = controller.videoMaterials;

      if (videos.isEmpty) {
        return const SizedBox.shrink();
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    gradient: AppTheme.videoGradient,
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                  ),
                  child: const Icon(Icons.video_library, color: AppTheme.surfaceColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        AppStrings.courseVideoLinks,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${videos.length} ${AppStrings.video}',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...videos.asMap().entries.map((entry) {
              final index = entry.key;
              final video = entry.value;
              return _VideoLinkCard(
                video: video,
                index: index + 1,
              );
            }),
          ],
        ),
      );
    });
  }

  Widget _buildPdfSection() {
    return Obx(() {
      final pdfs = controller.pdfMaterials;

      if (pdfs.isEmpty) {
        return const SizedBox.shrink();
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    gradient: AppTheme.pdfGradient,
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                  ),
                  child: const Icon(Icons.picture_as_pdf, color: AppTheme.surfaceColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        AppStrings.coursePdfFiles,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${pdfs.length} ${AppStrings.pdfDocuments}',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...pdfs.asMap().entries.map((entry) {
              final index   = entry.key;
              final pdf     = entry.value;
              final session = controller.currentSession.value;
              return _PdfLinkCard(
                pdf:       pdf,
                index:     index + 1,
                seanceId:  session?.id,
                startPage: session?.startPage,
                endPage:   session?.endPage,
              );
            }),
          ],
        ),
      );
    });
  }

  Widget _buildAudioSection() {
    return Obx(() {
      final audios = controller.audioMaterials;

      if (audios.isEmpty) {
        return const SizedBox.shrink();
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    gradient: AppTheme.audioGradient,
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                  ),
                  child: const Icon(Icons.headphones, color: AppTheme.surfaceColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        AppStrings.courseAudioFiles,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${audios.length} ${AppStrings.audioResources}',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...audios.asMap().entries.map((entry) {
              final index = entry.key;
              final audio = entry.value;
              return _AudioLinkCard(
                audio: audio,
                index: index + 1,
              );
            }),
          ],
        ),
      );
    });
  }

  Widget _buildExercisesButton() {
    return Obx(() {
      final session = controller.currentSession.value;
      if (session == null) return const SizedBox.shrink();

      // Check if quiz has been attempted
      final bool quizPassed = session.quizPassed;
      final double? quizScore = session.quizScore;

      if (quizScore != null) {
        // Show quiz results (passed or failed)
        final Color resultColor = quizPassed ? AppTheme.success : Colors.orange.shade700;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  resultColor.withOpacity(0.9),
                  resultColor,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: resultColor.withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => Get.toNamed(
                  AppRoutes.randomQuiz
                      .replaceFirst(':type', 'seance')
                      .replaceFirst(':id', session.id),
                  parameters: {
                    if (controller.currentFormationId.value.isNotEmpty)
                      'formation_id': controller.currentFormationId.value,
                  },
                ),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceColor.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${quizScore.toInt()}%',
                              style: const TextStyle(
                                color: AppTheme.surfaceColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            Icon(
                              quizPassed ? Icons.check_circle : Icons.replay,
                              color: AppTheme.surfaceColor,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              quizPassed ? 'الاختبار مكتمل ✓' : 'نتيجة التمرين',
                              style: const TextStyle(
                                color: AppTheme.surfaceColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'اضغط لعرض النتائج والتصحيح',
                              style: TextStyle(
                                color: AppTheme.surfaceColor.withOpacity(0.8),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios, color: AppTheme.surfaceColor, size: 18),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }

      // Quiz not passed yet - show button to take quiz
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: AppTheme.exerciseGradient,
            borderRadius: BorderRadius.all(Radius.circular(16)),
            boxShadow: [
              BoxShadow(
                color: AppTheme.shadowDark,
                blurRadius: 12,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => Get.toNamed(
                AppRoutes.randomQuiz
                    .replaceFirst(':type', 'seance')
                    .replaceFirst(':id', session.id),
                parameters: {
                  if (controller.currentFormationId.value.isNotEmpty)
                    'formation_id': controller.currentFormationId.value,
                },
              ),
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceColor.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.quiz, color: AppTheme.surfaceColor, size: 28),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            AppStrings.exercisesQCM,
                            style: TextStyle(
                              color: AppTheme.surfaceColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'اختبر فهمك للمقرر',
                            style: TextStyle(
                              color: AppTheme.surfaceColor.withOpacity(0.8),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios, color: AppTheme.surfaceColor, size: 18),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildBottomSheet() {
    return Obx(() {
      final session = controller.currentSession.value;
      if (session == null) return const SizedBox.shrink();

      // Compute validation state from sessions list:
      // Find the current session's index in the list
      final sessions = controller.sessions;
      final currentIndex = sessions.indexWhere((s) => s.id == session.id);
      final isFirstSession = currentIndex <= 0;

      // Check if previous session is validated (completed)
      bool previousSessionValidated = true;
      if (!isFirstSession && currentIndex > 0) {
        final previousSession = sessions[currentIndex - 1];
        previousSessionValidated = previousSession.isCompleted;
      }

      // Determine validation state via les 2 tests :
      // TEST 1 : quiz envoyé (session.quizSubmitted)
      // TEST 2 : séance complète (session.seanceCompleted || session.isCompleted)
      // séance validée = TEST1 ET TEST2 (si quiz) OU TEST2 seul (sans quiz) = isFullyValidated
      final bool previousRequired = !isFirstSession && !previousSessionValidated;

      // Quiz considéré fait si l'un des signaux suivants est vrai :
      //   - quizSubmitted (champ direct de l'API séances corrigée)
      //   - quizScore != null  (score retourné = quiz soumis)
      //   - quizPassed  (quiz réussi = forcément soumis)
      //   - seanceCompleted || isCompleted (séance marquée complète = quiz était OK)
      final bool quizDone = session.quizSubmitted
          || session.quizScore != null
          || session.quizPassed
          || session.seanceCompleted
          || session.isCompleted;
      final bool quizRequired = session.hasQuiz && !quizDone;
      final bool canComplete = !session.isFullyValidated && !previousRequired && !quizRequired;

      // Determine button text, icon, and color based on state
      String buttonText;
      IconData buttonIcon;
      Color buttonColor;

      if (session.isFullyValidated) {
        buttonText = AppStrings.sessionComplete;
        buttonIcon = Icons.check_circle;
        buttonColor = AppTheme.textLight;
      } else if (previousRequired) {
        buttonText = 'يجب تأكيد المقرر السابق';
        buttonIcon = Icons.lock_outline;
        buttonColor = Colors.orange;
      } else if (quizRequired) {
        buttonText = 'الذهاب للاختبار';
        buttonIcon = Icons.quiz;
        buttonColor = Colors.orange.shade700;
      } else {
        buttonText = AppStrings.markComplete;
        buttonIcon = Icons.check;
        buttonColor = AppTheme.success;
      }

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        color: AppTheme.surfaceColor,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                  onPressed: canComplete
                      ? () => controller.markSessionComplete(
                            session.id,
                            // Priorité : formationId de la session (toujours dans la réponse API)
                            // Fallback : currentFormationId du controller
                            formationId: session.formationId.isNotEmpty
                                ? session.formationId
                                : (controller.currentFormationId.value.isNotEmpty
                                    ? controller.currentFormationId.value
                                    : null),
                          )
                      : (previousRequired
                          ? () {
                              if (currentIndex > 0) {
                                final previousSession = sessions[currentIndex - 1];
                                controller.currentSession.value = previousSession;
                                controller.loadSessionMaterials(previousSession.id);
                                Get.offNamed(
                                  AppRoutes.sessionDetail.replaceFirst(':id', previousSession.id),
                                );
                              }
                            }
                          : (quizRequired
                              ? () => Get.toNamed(
                                    AppRoutes.randomQuiz
                                        .replaceFirst(':type', 'seance')
                                        .replaceFirst(':id', session.id),
                                    parameters: {
                                      if (controller.currentFormationId.value.isNotEmpty)
                                        'formation_id': controller.currentFormationId.value,
                                    },
                                  )
                              : null)),
                  icon: Icon(buttonIcon),
                  label: Text(buttonText),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: canComplete
                        ? buttonColor
                        : (previousRequired
                        ? Colors.orange
                        : (quizRequired
                        ? AppTheme.warning
                        : AppTheme.borderColor)),
                    foregroundColor: AppTheme.surfaceColor,
                    disabledBackgroundColor: Colors.grey.shade400,
                    disabledForegroundColor: Colors.white70,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        );
    });
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;

  const _InfoChip({required this.icon, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    final chipColor = color ?? AppTheme.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: chipColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: chipColor),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: chipColor, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _VideoLinkCard extends StatelessWidget {
  final SessionMaterial video;
  final int index;

  const _VideoLinkCard({
    required this.video,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _openVideo,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 70,
                  height: 55,
                  decoration: const BoxDecoration(
                    gradient: AppTheme.videoGradient,
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceColor.withOpacity(0.9),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.play_arrow_rounded,
                          color: AppTheme.primaryColor,
                          size: 20,
                        ),
                      ),
                      Positioned(
                        top: 4,
                        left: 4,
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$index',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        video.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.access_time, size: 14, color: AppTheme.textLight),
                          const SizedBox(width: 4),
                          Text(
                            video.formattedDuration.isNotEmpty
                                ? video.formattedDuration
                                : '--:--',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              AppStrings.video,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.play_circle_outline, color: AppTheme.surfaceColor, size: 16),
                      SizedBox(width: 4),
                      Text(
                        AppStrings.watchVideo,
                        style: TextStyle(
                          color: AppTheme.surfaceColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openVideo() {
    Get.toNamed(
      AppRoutes.videoPlayer,
      arguments: {
        'url': video.url,
        'title': video.title,
      },
    );
  }
}

class _PdfLinkCard extends StatelessWidget {
  final SessionMaterial pdf;
  final int index;
  final String? seanceId;
  final int? startPage;
  final int? endPage;

  const _PdfLinkCard({
    required this.pdf,
    required this.index,
    this.seanceId,
    this.startPage,
    this.endPage,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.pdfColor.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.pdfColor.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _openPdf,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 55,
                  height: 55,
                  decoration: const BoxDecoration(
                    gradient: AppTheme.pdfGradient,
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Icon(
                        Icons.picture_as_pdf,
                        color: AppTheme.surfaceColor,
                        size: 28,
                      ),
                      Positioned(
                        top: 4,
                        left: 4,
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$index',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.pdfColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pdf.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.description, size: 14, color: AppTheme.textLight),
                          const SizedBox(width: 4),
                          Text(
                            pdf.formattedFileSize.isNotEmpty
                                ? pdf.formattedFileSize
                                : 'PDF',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.pdfColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'PDF',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.pdfColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Download button
                IconButton(
                  onPressed: () => _downloadPdf(),
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.inputFillColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.download, color: AppTheme.pdfColor, size: 20),
                  ),
                ),
                const SizedBox(width: 4),
                // Open button
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.pdfColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.open_in_new, color: AppTheme.surfaceColor, size: 16),
                      SizedBox(width: 4),
                      Text(
                        AppStrings.openPdf,
                        style: TextStyle(
                          color: AppTheme.surfaceColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openPdf() async {
    final hasRange = seanceId != null &&
        startPage != null &&
        endPage != null &&
        startPage! > 0 &&
        endPage! >= startPage!;

    if (hasRange) {
      // Afficher un loader pendant la résolution serveur
      Get.dialog(
        const Center(child: CircularProgressIndicator()),
        barrierDismissible: false,
      );
      try {
        final svc = SeancePdfService();
        final result = await svc.resolve(
          seanceId:    seanceId!,
          startPage:   startPage,
          endPage:     endPage,
          fallbackUrl: pdf.url,
        );
        Get.back(); // fermer loader
        if (result != null) {
          Get.toNamed(AppRoutes.pdfViewer, arguments: {
            'url':       result.pdfUrl,
            'title':     pdf.title,
            'startPage': result.startPage,
          });
          return;
        }
      } catch (_) {
        if (Get.isDialogOpen == true) Get.back();
      }
    }

    // Fallback : ouvrir le PDF complet
    Get.toNamed(AppRoutes.pdfViewer, arguments: {
      'url':   pdf.url,
      'title': pdf.title,
    });
  }

  void _downloadPdf() {
    final fileName = '${pdf.title.replaceAll(' ', '_')}.pdf';

    // Show quick snackbar and start download
    Get.snackbar(
      'جاري التحميل',
      fileName,
      backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
      colorText: AppTheme.primaryColor,
      duration: const Duration(seconds: 2),
      icon: const Icon(Icons.download, color: AppTheme.primaryColor),
    );

    // Start download with notification
    DownloadService().downloadFile(
      url: pdf.url,
      fileName: fileName,
      fileType: 'PDF',
      onSuccess: (path) {
        debugPrint('📥 PDF saved to: $path');
      },
      onError: (error) {
        Get.snackbar(
          'فشل التحميل',
          error,
          backgroundColor: AppTheme.errorBg,
          colorText: AppTheme.error,
        );
      },
    );
  }
}

class _AudioLinkCard extends StatelessWidget {
  final SessionMaterial audio;
  final int index;

  const _AudioLinkCard({
    required this.audio,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.audioColor.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.audioColor.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _openAudio,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 55,
                  height: 55,
                  decoration: const BoxDecoration(
                    gradient: AppTheme.audioGradient,
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Icon(
                        Icons.headphones,
                        color: AppTheme.surfaceColor,
                        size: 28,
                      ),
                      Positioned(
                        top: 4,
                        left: 4,
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$index',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.audioColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        audio.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.access_time, size: 14, color: AppTheme.textLight),
                          const SizedBox(width: 4),
                          Text(
                            audio.formattedDuration.isNotEmpty
                                ? audio.formattedDuration
                                : '--:--',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.audioColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'صوت',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.audioColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Download button
                IconButton(
                  onPressed: () => _downloadAudio(),
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.inputFillColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.download, color: AppTheme.audioColor, size: 20),
                  ),
                ),
                const SizedBox(width: 4),
                // Play button
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.audioColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.play_arrow, color: AppTheme.surfaceColor, size: 16),
                      SizedBox(width: 4),
                      Text(
                        AppStrings.playAudio,
                        style: TextStyle(
                          color: AppTheme.surfaceColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openAudio() {
    Get.toNamed(
      AppRoutes.audioPlayer,
      arguments: {
        'url': audio.url,
        'title': audio.title,
      },
    );
  }

  void _downloadAudio() {
    final fileName = '${audio.title.replaceAll(' ', '_')}.mp3';

    // Show quick snackbar and start download
    Get.snackbar(
      'جاري التحميل',
      fileName,
      backgroundColor: AppTheme.audioColor.withOpacity(0.1),
      colorText: AppTheme.audioColor,
      duration: const Duration(seconds: 2),
      icon: const Icon(Icons.download, color: AppTheme.audioColor),
    );

    // Start download with notification
    DownloadService().downloadFile(
      url: audio.url,
      fileName: fileName,
      fileType: 'صوت',
      onSuccess: (path) {
        debugPrint('📥 Audio saved to: $path');
      },
      onError: (error) {
        Get.snackbar(
          'فشل التحميل',
          error,
          backgroundColor: AppTheme.errorBg,
          colorText: AppTheme.error,
        );
      },
    );
  }
}

/// Simplified PDF Viewer that handles downloading and local storage
/// Displays entire PDF without page restrictions
class CachedPdfViewer extends StatefulWidget {
  final String pdfUrl;
  final Map<String, String>? headers;
  final PdfViewerController? controller;
  final Function(PdfPageChangedDetails)? onPageChanged;
  final int initialPageNumber;
  final bool enableDoubleTapZooming;
  final bool enableTextSelection;
  final bool canShowScrollHead;
  final bool canShowScrollStatus;
  final bool canShowPaginationDialog;

  const CachedPdfViewer({
    super.key,
    required this.pdfUrl,
    this.headers,
    this.controller,
    this.onPageChanged,
    this.initialPageNumber = 1,
    this.enableDoubleTapZooming = true,
    this.enableTextSelection = true,
    this.canShowScrollHead = true,
    this.canShowScrollStatus = true,
    this.canShowPaginationDialog = true,
  });

  @override
  State<CachedPdfViewer> createState() => _CachedPdfViewerState();
}

class _CachedPdfViewerState extends State<CachedPdfViewer> {
  String? _localFilePath;
  // ignore: unused_field - used for loading state tracking
  bool _isLoading = true;
  bool _isDownloading = false;
  double _downloadProgress = 0.0;
  String? _error;

  late PdfViewerController _internalController;
  // ignore: unused_field - tracked for future page display enhancements
  int _currentPage = 1;
  // ignore: unused_field - tracked for future page display enhancements
  int _totalPages = 0;

  @override
  void initState() {
    super.initState();
    _internalController = widget.controller ?? PdfViewerController();
    _currentPage = widget.initialPageNumber;
    if (!kIsWeb) {
      _checkLocalFile();
    }
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _internalController.dispose();
    }
    super.dispose();
  }

  void _onPageChanged(PdfPageChangedDetails details) {
    if (mounted) {
      setState(() {
        _currentPage = details.newPageNumber;
      });
    }
    widget.onPageChanged?.call(details);
  }

  void _onDocumentLoaded(PdfDocumentLoadedDetails details) {
    if (mounted) {
      setState(() {
        _totalPages = details.document.pages.count;
      });
    }
  }

  /// Handle PDF load error - delete corrupted file and retry download
  Future<void> _handleLoadError() async {
    try {
      if (_localFilePath != null) {
        final file = File(_localFilePath!);
        if (await file.exists()) {
          await file.delete();
          debugPrint('📄 Deleted corrupted PDF file: $_localFilePath');
        }
      }
      if (mounted) {
        setState(() {
          _localFilePath = null;
          _error = null;
        });
        // Retry download
        _downloadPdfDirectly();
      }
    } catch (e) {
      debugPrint('Error handling load failure: $e');
      if (mounted) {
        setState(() {
          _error = 'فشل تحميل الملف. اضغط لإعادة المحاولة.';
        });
      }
    }
  }

  /// Generate unique filename from URL
  String _generateFileName(String url) {
    final uri = Uri.tryParse(url);
    if (uri != null && uri.pathSegments.isNotEmpty) {
      final lastSegment = uri.pathSegments.last;
      if (lastSegment.endsWith('.pdf')) {
        return lastSegment;
      }
    }
    return '${url.hashCode.abs()}.pdf';
  }

  Future<void> _checkLocalFile() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final appDocDir = await getApplicationDocumentsDirectory();
      final fileName = _generateFileName(widget.pdfUrl);
      final filePath = '${appDocDir.path}/course_pdfs/$fileName';
      final file = File(filePath);

      if (await file.exists()) {
        final fileLength = await file.length();
        if (fileLength > 100) {
          // Check if file is a valid PDF by reading the header
          final bytes = await file.openRead(0, 8).first;
          final header = String.fromCharCodes(bytes.take(5));
          if (header == '%PDF-') {
            debugPrint('📄 Using cached PDF: $filePath (${fileLength} bytes)');
            if (mounted) {
              setState(() {
                _localFilePath = filePath;
                _isLoading = false;
              });
            }
            return;
          } else {
            debugPrint('📄 Cached file is not a valid PDF, re-downloading');
            await file.delete();
          }
        } else {
          debugPrint('📄 Cached file is too small (${fileLength} bytes), re-downloading');
          await file.delete();
        }
      }

      // File doesn't exist or invalid, start download
      _downloadPdfDirectly();
    } catch (e) {
      debugPrint('Error checking local file: $e');
      // Try downloading anyway
      _downloadPdfDirectly();
    }
  }

  Future<void> _downloadPdfDirectly() async {
    try {
      setState(() {
        _isDownloading = true;
        _isLoading = false;
        _error = null;
      });

      final appDocDir = await getApplicationDocumentsDirectory();
      final fileName = _generateFileName(widget.pdfUrl);
      final saveDir = Directory('${appDocDir.path}/course_pdfs');
      if (!await saveDir.exists()) {
        await saveDir.create(recursive: true);
      }

      final filePath = '${saveDir.path}/$fileName';
      final dio = createSecureDio();

      await dio.download(
        widget.pdfUrl,
        filePath,
        onReceiveProgress: (received, total) {
          if (total != -1 && mounted) {
            setState(() {
              _downloadProgress = received / total;
            });
          }
        },
        options: Options(
          headers: widget.headers,
        ),
      );

      if (mounted) {
        setState(() {
          _localFilePath = filePath;
          _isDownloading = false;
        });
      }

    } catch (e) {
      debugPrint('Download error: $e');
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _error = 'فشل التحميل. اضغط لإعادة المحاولة.';
        });
      }
    }
  }

  Widget _buildPdfViewerWithPageBar(Widget pdfViewer) {
    // Wrap with NotificationListener to absorb scroll events
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) => true,
      child: pdfViewer,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return _buildPdfViewerWithPageBar(
        SfPdfViewer.network(
          widget.pdfUrl,
          headers: widget.headers,
          controller: _internalController,
          onPageChanged: _onPageChanged,
          onDocumentLoaded: _onDocumentLoaded,
          initialPageNumber: widget.initialPageNumber,
          canShowScrollHead: widget.canShowScrollHead,
          canShowScrollStatus: widget.canShowScrollStatus,
          enableDoubleTapZooming: widget.enableDoubleTapZooming,
          enableTextSelection: widget.enableTextSelection,
          canShowPaginationDialog: widget.canShowPaginationDialog,
        ),
      );
    }

    if (_localFilePath != null) {
      return _buildPdfViewerWithPageBar(
        SfPdfViewer.file(
          File(_localFilePath!),
          controller: _internalController,
          onPageChanged: _onPageChanged,
          onDocumentLoaded: _onDocumentLoaded,
          onDocumentLoadFailed: (details) {
            debugPrint('📄 PDF Load Failed: ${details.error}');
            // Delete corrupted file and retry download
            _handleLoadError();
          },
          initialPageNumber: widget.initialPageNumber,
          canShowScrollHead: widget.canShowScrollHead,
          canShowScrollStatus: widget.canShowScrollStatus,
          enableDoubleTapZooming: widget.enableDoubleTapZooming,
          enableTextSelection: widget.enableTextSelection,
          canShowPaginationDialog: widget.canShowPaginationDialog,
        ),
      );
    }

    if (_isDownloading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'جاري تحميل الملف... ${(_downloadProgress * 100).toInt()}%',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: 200,
              child: LinearProgressIndicator(value: _downloadProgress),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 16),
            Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _downloadPdfDirectly,
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      );
    }

    return const Center(child: CircularProgressIndicator());
  }
}

/// Optimized fullscreen PDF viewer - supports both cached files and URLs
class _FullscreenPdfPage extends StatefulWidget {
  final String pdfUrl;
  final String title;

  const _FullscreenPdfPage({
    required this.pdfUrl,
    required this.title,
  });

  @override
  State<_FullscreenPdfPage> createState() => _FullscreenPdfPageState();
}

class _FullscreenPdfPageState extends State<_FullscreenPdfPage> {
  String? _localFilePath;
  bool _isLoading = true;
  bool _isDownloading = false;
  double _downloadProgress = 0.0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _checkCachedFile();
  }

  /// Check if file is already cached for instant loading
  Future<void> _checkCachedFile() async {
    try {
      if (kIsWeb) {
        setState(() => _isLoading = false);
        return;
      }

      final appDocDir = await getApplicationDocumentsDirectory();
      final fileName = _generateFileName(widget.pdfUrl);
      final filePath = '${appDocDir.path}/course_pdfs/$fileName';
      final file = File(filePath);

      if (await file.exists() && await file.length() > 100) {
        // Quick validation
        final bytes = await file.openRead(0, 8).first;
        final header = String.fromCharCodes(bytes.take(5));
        if (header == '%PDF-') {
          debugPrint('📄 Fullscreen: Using cached PDF instantly');
          if (mounted) {
            setState(() {
              _localFilePath = filePath;
              _isLoading = false;
            });
          }
          return;
        }
      }

      // Not cached, download
      _downloadPdf();
    } catch (e) {
      debugPrint('Error checking cache: $e');
      _downloadPdf();
    }
  }

  String _generateFileName(String url) {
    final uri = Uri.tryParse(url);
    if (uri != null && uri.pathSegments.isNotEmpty) {
      final lastSegment = uri.pathSegments.last;
      if (lastSegment.endsWith('.pdf')) {
        return lastSegment;
      }
    }
    return '${url.hashCode.abs()}.pdf';
  }

  Future<void> _downloadPdf() async {
    try {
      setState(() {
        _isDownloading = true;
        _isLoading = false;
      });

      final appDocDir = await getApplicationDocumentsDirectory();
      final fileName = _generateFileName(widget.pdfUrl);
      final saveDir = Directory('${appDocDir.path}/course_pdfs');
      if (!await saveDir.exists()) {
        await saveDir.create(recursive: true);
      }

      final filePath = '${saveDir.path}/$fileName';
      final dio = createSecureDio();

      await dio.download(
        widget.pdfUrl,
        filePath,
        onReceiveProgress: (received, total) {
          if (total != -1 && mounted) {
            setState(() => _downloadProgress = received / total);
          }
        },
        options: Options(
          headers: {'X-Student-ID': AuthService().studentId ?? ''},
        ),
      );

      if (mounted) {
        setState(() {
          _localFilePath = filePath;
          _isDownloading = false;
        });
      }
    } catch (e) {
      debugPrint('Download error: $e');
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _error = 'فشل تحميل الملف';
        });
      }
    }
  }

  /// Handle corrupted PDF - delete and re-download automatically
  Future<void> _handleCorruptedPdf() async {
    debugPrint('📄 Handling corrupted PDF - will delete and re-download');
    try {
      final appDocDir = await getApplicationDocumentsDirectory();
      final fileName = _generateFileName(widget.pdfUrl);
      final filePath = '${appDocDir.path}/course_pdfs/$fileName';
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        debugPrint('📄 Deleted corrupted PDF file');
      }
    } catch (e) {
      debugPrint('📄 Error deleting corrupted file: $e');
    }

    // Reset state and re-download
    if (mounted) {
      setState(() {
        _localFilePath = null;
        _error = null;
      });
    }

    await _downloadPdf();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title, style: const TextStyle(fontSize: 16)),
        backgroundColor: AppTheme.pdfColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    // Web: use network viewer
    if (kIsWeb) {
      return SfPdfViewer.network(
        widget.pdfUrl,
        headers: {'X-Student-ID': AuthService().studentId ?? ''},
        enableDoubleTapZooming: true,
        enableTextSelection: true,
        canShowScrollHead: true,
        canShowScrollStatus: true,
      );
    }

    // Local file ready: display immediately
    if (_localFilePath != null) {
      return SfPdfViewer.file(
        File(_localFilePath!),
        enableDoubleTapZooming: true,
        enableTextSelection: true,
        canShowScrollHead: true,
        canShowScrollStatus: true,
        onDocumentLoadFailed: (details) {
          debugPrint('PDF load failed: ${details.error}');
          // Auto-retry: delete corrupted file and re-download
          _handleCorruptedPdf();
        },
      );
    }

    // Downloading
    if (_isDownloading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.pdfColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.download_rounded, size: 40, color: AppTheme.pdfColor),
            ),
            const SizedBox(height: 24),
            Text(
              'جاري تحميل الملف... ${(_downloadProgress * 100).toInt()}%',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 200,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: _downloadProgress,
                  backgroundColor: Colors.grey.shade200,
                  valueColor: AlwaysStoppedAnimation(AppTheme.pdfColor),
                  minHeight: 8,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Error
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 16),
            Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _downloadPdf,
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.pdfColor,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    // Loading
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: AppTheme.pdfColor),
          const SizedBox(height: 16),
          Text(
            'جاري التحضير...',
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}