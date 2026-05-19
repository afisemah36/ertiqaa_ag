import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:get/get.dart';
import 'package:dio/dio.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/download_service.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/network/api_client.dart';

import 'package:path_provider/path_provider.dart';

/// Professional PDF Viewer Page
/// Downloads PDF first for reliable viewing, with caching and error handling
class PdfViewerPage extends StatefulWidget {
  const PdfViewerPage({super.key});

  @override
  State<PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends State<PdfViewerPage> {
  // State variables
  String? _localFilePath;
  bool _isLoading = true;
  bool _isDownloading = false;
  double _downloadProgress = 0.0;
  String? _error;
  int _currentPage = 0;
  int _totalPages = 0;
  bool _isReady = false;
  
  // PDF Controller
  PDFViewController? _pdfController;
  
  // PDF info from arguments
  late String _pdfUrl;
  late String _title;
  int _startPage = 0; // 0-indexé, page initiale (pour fallback sans extraction)
  
  // Dio for downloading
  final Dio _dio = createSecureDio();
  CancelToken? _cancelToken;

  @override
  void initState() {
    super.initState();
    
    // Get arguments
    final args = Get.arguments as Map<String, dynamic>?;
    _pdfUrl    = args?['url']       ?? '';
    _title     = args?['title']     ?? 'ملف PDF';
    // startPage : 1-indexé depuis l'appelant → converti en 0-indexé pour PDFView
    final sp   = args?['startPage'] as int?;
    _startPage = (sp != null && sp > 1) ? sp - 1 : 0;
    
    debugPrint('📄 PDF Viewer - URL: $_pdfUrl');
    
    if (_pdfUrl.isNotEmpty) {
      // On web, open in new tab directly
      if (kIsWeb) {
        _openPdfInBrowser();
      } else {
        _loadPdf();
      }
    } else {
      setState(() {
        _isLoading = false;
        _error = 'رابط الملف غير صالح';
      });
    }
  }

  /// Open PDF in browser (for web platform)
  Future<void> _openPdfInBrowser() async {
    try {
      final uri = Uri.parse(_pdfUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        // Go back since we opened in new tab
        Get.back();
      } else {
        setState(() {
          _isLoading = false;
          _error = 'لا يمكن فتح الملف في المتصفح';
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = 'حدث خطأ: $e';
      });
    }
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    _dio.close();
    super.dispose();
  }

  /// Load PDF - check cache first (with validation), then download
  Future<void> _loadPdf() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      // Get document directory for persistent storage
      final appDocDir = await getApplicationDocumentsDirectory();
      final fileName = _generateFileName(_pdfUrl);
      final filePath = '${appDocDir.path}/course_pdfs/$fileName';
      final file = File(filePath);

      // Check if file exists and is valid
      if (await file.exists()) {
        final fileLength = await file.length();
        if (fileLength > 100) {
          // Validate PDF by checking header
          try {
            final bytes = await file.openRead(0, 8).first;
            final header = String.fromCharCodes(bytes.take(5));
            if (header == '%PDF-') {
              debugPrint('📄 Using valid cached PDF: $filePath ($fileLength bytes)');
              setState(() {
                _localFilePath = filePath;
                _isLoading = false;
                _isDownloading = false;
              });
              return;
            } else {
              debugPrint('📄 Cached file is not a valid PDF (header: $header), re-downloading');
              await file.delete();
            }
          } catch (e) {
            debugPrint('📄 Error reading cached file header: $e');
            await file.delete();
          }
        } else {
          debugPrint('📄 Cached file is too small ($fileLength bytes), re-downloading');
          await file.delete();
        }
      }

      // File doesn't exist or was invalid, download it
      setState(() {
        _isDownloading = true;
      });

      // Create directory if needed
      await Directory('${appDocDir.path}/course_pdfs').create(recursive: true);

      // Download PDF
      debugPrint('📄 Downloading PDF from: $_pdfUrl');
      _cancelToken = CancelToken();
      
      await _dio.download(
        _pdfUrl,
        filePath,
        cancelToken: _cancelToken,
        onReceiveProgress: (received, total) {
          if (total != -1) {
            setState(() {
              _downloadProgress = received / total;
            });
          }
        },
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: true,
          headers: {
            'Accept': 'application/pdf',
            'X-Student-ID': AuthService().studentId ?? '',
          },
        ),
      );

      // Verify downloaded file is a valid PDF
      if (await file.exists()) {
        final fileLength = await file.length();
        if (fileLength > 100) {
          try {
            final bytes = await file.openRead(0, 8).first;
            final header = String.fromCharCodes(bytes.take(5));
            if (header == '%PDF-') {
              debugPrint('📄 PDF downloaded and validated: $filePath');
              setState(() {
                _localFilePath = filePath;
                _isLoading = false;
                _isDownloading = false;
              });
              return;
            } else {
              debugPrint('📄 Downloaded file is not a valid PDF');
              await file.delete();
              throw Exception('الملف المُحمّل ليس ملف PDF صالح');
            }
          } catch (e) {
            if (e is Exception && e.toString().contains('PDF')) {
              rethrow;
            }
            debugPrint('📄 Error validating downloaded file: $e');
            throw Exception('فشل التحقق من الملف');
          }
        } else {
          await file.delete();
          throw Exception('الملف المُحمّل فارغ أو تالف');
        }
      } else {
        throw Exception('فشل تحميل الملف');
      }
    } catch (e) {
      debugPrint('📄 PDF Error: $e');
      if (e is DioException && e.type == DioExceptionType.cancel) {
        return; // Cancelled by user
      }
      setState(() {
        _isLoading = false;
        _isDownloading = false;
        _error = _getErrorMessage(e);
      });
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
    // Fallback: use URL hash
    return '${url.hashCode.abs()}.pdf';
  }

  /// Get user-friendly error message
  String _getErrorMessage(dynamic error) {
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'انتهت مهلة الاتصال. تحقق من اتصال الإنترنت';
        case DioExceptionType.connectionError:
          return 'لا يوجد اتصال بالإنترنت';
        case DioExceptionType.badResponse:
          return 'الملف غير موجود أو الخادم لا يستجيب';
        default:
          return 'حدث خطأ أثناء تحميل الملف';
      }
    }
    return error.toString();
  }

  /// Retry download
  Future<void> _retry() async {
    // Clear local file if exists (might be corrupted)
    try {
      final appDocDir = await getApplicationDocumentsDirectory();
      final fileName = _generateFileName(_pdfUrl);
      final filePath = '${appDocDir.path}/course_pdfs/$fileName';
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
    
    await _loadPdf();
  }

  /// Handle corrupted PDF - delete and re-download automatically
  Future<void> _handleCorruptedPdf() async {
    debugPrint('📄 Handling corrupted PDF - will delete and re-download');
    try {
      final appDocDir = await getApplicationDocumentsDirectory();
      final fileName = _generateFileName(_pdfUrl);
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
    setState(() {
      _localFilePath = null;
      _isReady = false;
      _error = null;
    });
    
    await _loadPdf();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: _buildBody(),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Text(
        _title,
        style: const TextStyle(fontSize: 16),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      actions: [
        if (_isReady && _totalPages > 0) ...[
          // Page indicator
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${_currentPage + 1} / $_totalPages',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          // Go to page
          IconButton(
            icon: const Icon(Icons.find_in_page),
            onPressed: () => _showGoToPageDialog(),
            tooltip: 'إنتقل إلى صفحة',
          ),
        ],
        // Download button - always visible when PDF is loaded
        if (_localFilePath != null) ...[
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: _downloadToDownloads,
            tooltip: 'تحميل إلى الهاتف',
          ),
          // Open with external app
          IconButton(
            icon: const Icon(Icons.open_in_new),
            onPressed: _openWithExternalApp,
            tooltip: 'فتح بتطبيق خارجي',
          ),
        ],
      ],
    );
  }

  /// Download PDF to public Downloads folder with notification
  void _downloadToDownloads() {
    final fileName = _generateFileName(_pdfUrl);
    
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
      url: _pdfUrl,
      fileName: fileName,
      fileType: 'PDF',
      onSuccess: (path) {
        debugPrint('📥 PDF saved to: $path');
      },
      onError: (error) {
        Get.snackbar(
          'فشل التحميل',
          error,
          backgroundColor: Colors.red.shade100,
          colorText: Colors.red.shade900,
        );
      },
    );
  }

  /// Open PDF with external app
  Future<void> _openWithExternalApp() async {
    if (_localFilePath != null) {
      await DownloadService().openFile(_localFilePath!);
    }
  }

  Widget _buildBody() {
    // Error state
    if (_error != null) {
      return _buildErrorView();
    }

    // Downloading state
    if (_isDownloading) {
      return _buildDownloadingView();
    }

    // Loading state
    if (_isLoading || _localFilePath == null) {
      return _buildLoadingView();
    }

    // PDF viewer
    return _buildPdfViewer();
  }

  Widget _buildLoadingView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const CircularProgressIndicator(
              color: AppTheme.primaryColor,
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'جاري تحضير الملف...',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDownloadingView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Download icon with animation
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.download_rounded,
                size: 48,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(height: 32),
            
            // Progress text
            Text(
              'جاري تحميل الملف...',
              style: TextStyle(
                color: Colors.grey.shade700,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${(_downloadProgress * 100).toStringAsFixed(0)}%',
              style: TextStyle(
                color: AppTheme.primaryColor,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            
            // Progress bar
            SizedBox(
              width: 200,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: _downloadProgress,
                  backgroundColor: Colors.grey.shade200,
                  valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                  minHeight: 8,
                ),
              ),
            ),
            const SizedBox(height: 32),
            
            // Cancel button
            TextButton.icon(
              onPressed: () {
                _cancelToken?.cancel();
                Get.back();
              },
              icon: const Icon(Icons.close),
              label: const Text('إلغاء'),
              style: TextButton.styleFrom(
                foregroundColor: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Error icon
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 64,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 24),
            
            // Error title
            const Text(
              'تعذر فتح الملف',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            
            // Error message
            Text(
              _error!,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            
            // Action buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: () => Get.back(),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('رجوع'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                ),
                const SizedBox(width: 16),
                ElevatedButton.icon(
                  onPressed: _retry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('إعادة المحاولة'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPdfViewer() {
    return PDFView(
      filePath: _localFilePath!,
      enableSwipe: true,
      swipeHorizontal: false,
      autoSpacing: true,
      pageFling: true,
      pageSnap: true,
      defaultPage: _currentPage > 0 ? _currentPage : _startPage,
      fitPolicy: FitPolicy.BOTH,
      preventLinkNavigation: false,
      onRender: (pages) {
        setState(() {
          _totalPages = pages ?? 0;
          _isReady = true;
        });
      },
      onError: (error) {
        debugPrint('📄 PDF Render Error: $error');
        // PDF failed to render - likely corrupted, auto-retry download
        _handleCorruptedPdf();
      },
      onPageError: (page, error) {
        debugPrint('📄 PDF Page $page Error: $error');
      },
      onViewCreated: (controller) {
        setState(() {
          _pdfController = controller;
        });
      },
      onPageChanged: (page, total) {
        setState(() {
          _currentPage = page ?? 0;
          _totalPages = total ?? 0;
        });
      },
    );
  }

  Widget? _buildBottomBar() {
    if (!_isReady || _totalPages <= 1) {
      return null;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            // Next page (RTL)
            IconButton(
              onPressed: _currentPage < _totalPages - 1
                  ? () => _pdfController?.setPage(_currentPage + 1)
                  : null,
              icon: const Icon(Icons.chevron_right),
              color: AppTheme.primaryColor,
              iconSize: 28,
            ),
            
            // Page slider
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: AppTheme.primaryColor,
                  inactiveTrackColor: Colors.grey.shade300,
                  thumbColor: AppTheme.primaryColor,
                  overlayColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                  trackHeight: 4,
                ),
                child: Slider(
                  value: _currentPage.toDouble(),
                  min: 0,
                  max: (_totalPages - 1).toDouble(),
                  divisions: _totalPages > 1 ? _totalPages - 1 : 1,
                  onChanged: (value) {
                    _pdfController?.setPage(value.toInt());
                  },
                ),
              ),
            ),
            
            // Previous page (RTL)
            IconButton(
              onPressed: _currentPage > 0
                  ? () => _pdfController?.setPage(_currentPage - 1)
                  : null,
              icon: const Icon(Icons.chevron_left),
              color: AppTheme.primaryColor,
              iconSize: 28,
            ),
          ],
        ),
      ),
    );
  }

  void _showGoToPageDialog() {
    final controller = TextEditingController();
    
    Get.dialog(
      AlertDialog(
        title: const Text('إنتقل إلى صفحة'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            hintText: 'أدخل رقم الصفحة (1-$_totalPages)',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              final pageNum = int.tryParse(controller.text);
              if (pageNum != null && pageNum >= 1 && pageNum <= _totalPages) {
                _pdfController?.setPage(pageNum - 1);
                Get.back();
              } else {
                Get.snackbar(
                  'خطأ',
                  'رقم الصفحة غير صالح',
                  backgroundColor: Colors.red.shade100,
                  colorText: Colors.red.shade900,
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('إنتقال'),
          ),
        ],
      ),
    );
  }
}
