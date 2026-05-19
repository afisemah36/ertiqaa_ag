import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/hijri_date_converter.dart';
import '../../domain/entities/certificate.dart';
import '../controllers/certificates_controller.dart';

class CertificateDetailPage extends StatefulWidget {
  const CertificateDetailPage({super.key});

  @override
  State<CertificateDetailPage> createState() => _CertificateDetailPageState();
}

class _CertificateDetailPageState extends State<CertificateDetailPage> {
  final GlobalKey _repaintKey = GlobalKey();
  Certificate? _certificate;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCertificate();
  }

  Future<void> _loadCertificate() async {
    final id = Get.parameters['id'] ?? '';
    if (id.isEmpty) {
      setState(() => _isLoading = false);
      return;
    }
    // Find in controller cache first
    try {
      final controller = Get.find<CertificatesController>();
      final cert = controller.certificates.firstWhereOrNull((c) => c.id == id);
      if (cert != null) {
        setState(() {
          _certificate = cert;
          _isLoading = false;
        });
        return;
      }
    } catch (_) {}
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('الشهادة'),
        centerTitle: true,
        actions: [
          if (_certificate != null)
            IconButton(
              icon: const Icon(Icons.download),
              onPressed: _downloadPdf,
              tooltip: 'تحميل PDF',
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _certificate == null
              ? _buildError()
              : _buildCertificateView(),
    );
  }

  Widget _buildError() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text('لم يتم العثور على الشهادة', style: TextStyle(fontSize: 18)),
        ],
      ),
    );
  }

  Widget _buildCertificateView() {
    final cert = _certificate!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // A4 landscape certificate preview
          _buildA4Certificate(cert),
          const SizedBox(height: 24),
          // Action buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _downloadPdf,
                  icon: const Icon(Icons.download),
                  label: const Text('تحميل PDF'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _sharePdf,
                  icon: const Icon(Icons.share),
                  label: const Text('مشاركة'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  /// Builds the A4 landscape certificate widget (297:210 = ~1.41:1 ratio)
  Widget _buildA4Certificate(Certificate cert) {
    return RepaintBoundary(
      key: _repaintKey,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // A4 landscape ratio: width/height = 297/210 ≈ 1.414
          final width = constraints.maxWidth;
          final height = width / 1.414;

          return Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Stack(
              children: [
                // ── Decorative outer border ────────────────────────────────────
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.all(width * 0.02),
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: const Color(0xFFB8960C),
                          width: 3,
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
                // ── Inner border ───────────────────────────────────────────────
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.all(width * 0.025),
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: const Color(0xFFB8960C).withOpacity(0.4),
                          width: 1,
                        ),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),

                // ── Background gradient ────────────────────────────────────────
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.all(width * 0.03),
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFFFFFDF5),
                            Color(0xFFFFF8E7),
                            Color(0xFFFFFDF5),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                  ),
                ),

                // ── Corner decorations ─────────────────────────────────────────
                _cornerDecoration(width, height, top: true, left: false),
                _cornerDecoration(width, height, top: true, left: true),
                _cornerDecoration(width, height, top: false, left: false),
                _cornerDecoration(width, height, top: false, left: true),

                // ── Certificate content ────────────────────────────────────────
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: width * 0.08,
                      vertical: height * 0.06,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Top: Logo + platform name
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.asset(
                              'assets/images/logo.png',
                              height: height * 0.1,
                              fit: BoxFit.contain,
                            ),
                          ],
                        ),
                        SizedBox(height: height * 0.04),

                        // "شهادة إتمام" title
                        Text(
                          'شهادة إتمام',
                          style: TextStyle(
                            fontSize: width * 0.05,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1A237E),
                            letterSpacing: 2,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: height * 0.015),

                        // Divider
                        Row(
                          children: [
                            const Expanded(child: Divider(color: Color(0xFFB8960C), thickness: 1.5)),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: width * 0.02),
                              child: Icon(
                                Icons.workspace_premium,
                                color: const Color(0xFFB8960C),
                                size: width * 0.03,
                              ),
                            ),
                            const Expanded(child: Divider(color: Color(0xFFB8960C), thickness: 1.5)),
                          ],
                        ),
                        SizedBox(height: height * 0.03),

                        // "يُشهد بأن الطالب"
                        Text(
                          'يُشهد بأن الطالب / الطالبة',
                          style: TextStyle(
                            fontSize: width * 0.025,
                            color: Colors.grey.shade700,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: height * 0.02),

                        // Student name
                        Text(
                          cert.studentName,
                          style: TextStyle(
                            fontSize: width * 0.045,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: height * 0.02),

                        // "قد أتمَّ دراسة"
                        Text(
                          'قد أتمَّ دراسة دورة:',
                          style: TextStyle(
                            fontSize: width * 0.023,
                            color: Colors.grey.shade700,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: height * 0.015),

                        // Course name
                        Text(
                          cert.formationTitle,
                          style: TextStyle(
                            fontSize: width * 0.035,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1A237E),
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),

                        // Score if available
                        if (cert.finalGrade != null) ...[
                          SizedBox(height: height * 0.015),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: width * 0.03,
                              vertical: height * 0.01,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.success.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppTheme.success.withOpacity(0.4)),
                            ),
                            child: Text(
                              'بمعدل: ${cert.finalGrade!.toStringAsFixed(1)}%',
                              style: TextStyle(
                                fontSize: width * 0.022,
                                color: AppTheme.success,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],

                        SizedBox(height: height * 0.025),

                        // Divider
                        const Divider(color: Color(0xFFB8960C), thickness: 0.5),
                        SizedBox(height: height * 0.015),

                        // Date (dual: Gregorian + Hijri)
                        Text(
                          'صدر في: ${HijriDateConverter.formatDualDateWithMonthName(cert.issuedAt)}',
                          style: TextStyle(
                            fontSize: width * 0.02,
                            color: Colors.grey.shade600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _cornerDecoration(double w, double h, {required bool top, required bool left}) {
    final size = w * 0.06;
    return Positioned(
      top: top ? w * 0.015 : null,
      bottom: top ? null : w * 0.015,
      left: left ? w * 0.015 : null,
      right: left ? null : w * 0.015,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          border: Border(
            top: top ? const BorderSide(color: Color(0xFFB8960C), width: 2) : BorderSide.none,
            bottom: top ? BorderSide.none : const BorderSide(color: Color(0xFFB8960C), width: 2),
            left: left ? const BorderSide(color: Color(0xFFB8960C), width: 2) : BorderSide.none,
            right: left ? BorderSide.none : const BorderSide(color: Color(0xFFB8960C), width: 2),
          ),
        ),
      ),
    );
  }

  Future<Uint8List> _generatePdf() async {
    final cert = _certificate!;
    final pdf = pw.Document();

    final arabicFont = await PdfGoogleFonts.cairoRegular();
    final arabicBold = await PdfGoogleFonts.cairoBold();
    final amiriFont  = await PdfGoogleFonts.amiriRegular();
    final amiriBold  = await PdfGoogleFonts.amiriBold();

    // ── Palette (matching the HTML version) ───────────────────────────────
    const tealDark  = PdfColor(0.051, 0.200, 0.200); // #0D3333
    const tealMid   = PdfColor(0.079, 0.322, 0.322); // #145253
    const tealLight = PdfColor(0.102, 0.420, 0.427); // #1A6B6D
    const gold      = PdfColor(0.788, 0.659, 0.298); // #C9A84C
    const goldDark  = PdfColor(0.541, 0.408, 0.078); // #8A6814
    const goldLight = PdfColor(0.941, 0.816, 0.502); // #F0D080
    const white     = PdfColors.white;
    const greyMid   = PdfColor(0.267, 0.267, 0.267); // #444
    const greyLight = PdfColor(0.533, 0.533, 0.533); // #888
    const creamText = PdfColor(0.941, 0.878, 0.627); // #F0E0A0

    final issuedStr = HijriDateConverter.formatDualDateWithMonthName(cert.issuedAt);
    final scoreStr  = cert.finalGrade != null
        ? 'النتيجة النهائية: ${cert.finalGrade!.toStringAsFixed(0)}%'
        : '';
    final certNum   = cert.certificateNumber.isNotEmpty
        ? cert.certificateNumber
        : cert.id;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: pw.EdgeInsets.zero,
        build: (pw.Context ctx) {
          return pw.Stack(
            children: [
              // ── White background ─────────────────────────────────────────
              pw.Positioned.fill(child: pw.Container(color: white)),

              // ── Top teal band ────────────────────────────────────────────
              pw.Positioned(
                top: 0, left: 0, right: 0,
                child: pw.SizedBox(
                  height: 80,
                  child: pw.Container(
                    decoration: const pw.BoxDecoration(
                      gradient: pw.LinearGradient(
                        colors: [tealLight, tealMid, tealDark],
                        begin: pw.Alignment.centerLeft,
                        end: pw.Alignment.centerRight,
                      ),
                    ),
                  ),
                ),
              ),

              // ── Bottom teal band ─────────────────────────────────────────
              pw.Positioned(
                bottom: 0, left: 0, right: 0,
                child: pw.SizedBox(
                  height: 30,
                  child: pw.Container(
                    decoration: const pw.BoxDecoration(
                      gradient: pw.LinearGradient(
                        colors: [tealMid, tealDark],
                      ),
                    ),
                  ),
                ),
              ),

              // ── Gold separator top ───────────────────────────────────────
              pw.Positioned(
                top: 80, left: 0, right: 0,
                child: pw.SizedBox(
                  height: 5,
                  child: pw.Container(
                    decoration: const pw.BoxDecoration(
                      gradient: pw.LinearGradient(
                        colors: [goldDark, gold, goldLight, gold, goldDark],
                      ),
                    ),
                  ),
                ),
              ),

              // ── Gold separator bottom ────────────────────────────────────
              pw.Positioned(
                bottom: 30, left: 0, right: 0,
                child: pw.SizedBox(
                  height: 5,
                  child: pw.Container(
                    decoration: const pw.BoxDecoration(
                      gradient: pw.LinearGradient(
                        colors: [goldDark, gold, goldLight, gold, goldDark],
                      ),
                    ),
                  ),
                ),
              ),

              // ── Outer gold frame ─────────────────────────────────────────
              pw.Positioned(
                top: 88, bottom: 38, left: 14, right: 14,
                child: pw.Container(
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: gold, width: 1.5),
                  ),
                ),
              ),

              // ── Header brand (in top band) ───────────────────────────────
              pw.Positioned(
                top: 0, left: 0, right: 0,
                child: pw.SizedBox(
                  height: 80,
                  child: pw.Center(
                    child: pw.Column(
                      mainAxisAlignment: pw.MainAxisAlignment.center,
                      children: [
                        pw.Text(
                          'ارتقـاء',
                          textDirection: pw.TextDirection.rtl,
                          style: pw.TextStyle(
                            font: amiriBold,
                            fontSize: 30,
                            color: creamText,
                            letterSpacing: 3,
                          ),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          'IRTIQAA ACADEMY',
                          style: pw.TextStyle(
                            font: arabicFont,
                            fontSize: 8,
                            color: PdfColor(0.941, 0.878, 0.627, 0.70),
                            letterSpacing: 5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // ── "شهادة إتمام" ribbon just below top band ────────────────
              pw.Positioned(
                top: 68, left: 0, right: 0,
                child: pw.Center(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 50, vertical: 5),
                    decoration: const pw.BoxDecoration(
                      gradient: pw.LinearGradient(
                        colors: [goldDark, gold, goldLight, gold, goldDark],
                      ),
                    ),
                    child: pw.Text(
                      'شهادة إتمام',
                      textDirection: pw.TextDirection.rtl,
                      style: pw.TextStyle(
                        font: amiriBold,
                        fontSize: 14,
                        color: white,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                ),
              ),

              // ── Main content ─────────────────────────────────────────────
              pw.Positioned(
                top: 100, bottom: 60, left: 28, right: 28,
                child: pw.Column(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    // Body block
                    pw.Column(
                      children: [
                        pw.SizedBox(height: 6),
                        pw.Text(
                          'تشهد أكاديمية ارتقاء بأن الطالب / الطالبة',
                          textDirection: pw.TextDirection.rtl,
                          style: pw.TextStyle(
                            font: arabicFont,
                            fontSize: 12,
                            color: greyLight,
                          ),
                        ),
                        pw.SizedBox(height: 8),
                        // Student name with underline
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                              horizontal: 24, vertical: 4),
                          decoration: const pw.BoxDecoration(
                            border: pw.Border(
                              bottom: pw.BorderSide(color: gold, width: 2),
                            ),
                          ),
                          child: pw.Text(
                            cert.studentName,
                            textDirection: pw.TextDirection.rtl,
                            style: pw.TextStyle(
                              font: amiriBold,
                              fontSize: 26,
                              color: tealMid,
                            ),
                          ),
                        ),
                        pw.SizedBox(height: 10),
                        pw.Text(
                          'قد أتمَّ بنجاحٍ جميعَ متطلبات دورة',
                          textDirection: pw.TextDirection.rtl,
                          style: pw.TextStyle(
                            font: arabicFont,
                            fontSize: 12,
                            color: greyMid,
                          ),
                        ),
                        pw.SizedBox(height: 6),
                        pw.Text(
                          cert.formationTitle,
                          textDirection: pw.TextDirection.rtl,
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            font: arabicBold,
                            fontSize: 16,
                            color: tealMid,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'واجتاز جميع الاختبارات والتقييمات المطلوبة بتميّز وجدارة',
                          textDirection: pw.TextDirection.rtl,
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            font: arabicFont,
                            fontSize: 11,
                            color: greyMid,
                          ),
                        ),
                        if (scoreStr.isNotEmpty) ...[
                          pw.SizedBox(height: 8),
                          pw.Container(
                            padding: const pw.EdgeInsets.symmetric(
                                horizontal: 24, vertical: 5),
                            decoration: pw.BoxDecoration(
                              color: tealMid,
                              borderRadius: pw.BorderRadius.circular(20),
                              border: pw.Border.all(color: gold, width: 1.5),
                            ),
                            child: pw.Text(
                              scoreStr,
                              textDirection: pw.TextDirection.rtl,
                              style: pw.TextStyle(
                                font: arabicBold,
                                fontSize: 11,
                                color: creamText,
                              ),
                            ),
                          ),
                        ],
                        pw.SizedBox(height: 6),
                        pw.Text(
                          'نسأل الله له التوفيق والثبات والمضيَّ في درب العلم ونشره',
                          textDirection: pw.TextDirection.rtl,
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            font: arabicFont,
                            fontSize: 9,
                            color: greyLight,
                          ),
                        ),
                      ],
                    ),

                    // Footer row: supervisor | date | platform
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        // Supervisor signature
                        pw.Expanded(
                          child: pw.Column(
                            children: [
                              pw.SizedBox(height: 20),
                              pw.Container(
                                width: 80,
                                height: 1,
                                color: greyMid,
                              ),
                              pw.SizedBox(height: 3),
                              pw.Text(
                                'المشرف العام',
                                textDirection: pw.TextDirection.rtl,
                                style: pw.TextStyle(
                                  font: arabicBold,
                                  fontSize: 9,
                                  color: greyMid,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Date
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.center,
                            children: [
                              pw.Text(
                                'تاريخ الإصدار',
                                textDirection: pw.TextDirection.rtl,
                                style: pw.TextStyle(
                                  font: arabicFont,
                                  fontSize: 8,
                                  color: greyLight,
                                ),
                              ),
                              pw.SizedBox(height: 3),
                              pw.Text(
                                issuedStr,
                                textDirection: pw.TextDirection.rtl,
                                textAlign: pw.TextAlign.center,
                                style: pw.TextStyle(
                                  font: arabicBold,
                                  fontSize: 10,
                                  color: tealMid,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Platform signature
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.center,
                            children: [
                              pw.SizedBox(height: 20),
                              pw.Container(
                                width: 80,
                                height: 1,
                                color: greyMid,
                              ),
                              pw.SizedBox(height: 3),
                              pw.Text(
                                'إدارة المنصة',
                                textDirection: pw.TextDirection.rtl,
                                style: pw.TextStyle(
                                  font: arabicBold,
                                  fontSize: 9,
                                  color: greyMid,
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

              // ── Certificate number (in bottom band) ──────────────────────
              pw.Positioned(
                bottom: 0, left: 0, right: 0,
                child: pw.SizedBox(
                  height: 30,
                  child: pw.Center(
                    child: pw.Text(
                      'رقم الشهادة: $certNum',
                      style: pw.TextStyle(
                        font: arabicFont,
                        fontSize: 8,
                        color: PdfColor(0.941, 0.878, 0.627, 0.85),
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  Future<void> _downloadPdf() async {
    final cert = _certificate!;
    // If API download URL is available, use the controller's download
    if (cert.downloadUrl != null && cert.downloadUrl!.isNotEmpty) {
      Get.find<CertificatesController>().downloadCertificate(cert.id);
      return;
    }
    // Otherwise generate locally and preview
    try {
      final pdfBytes = await _generatePdf();
      await Printing.layoutPdf(onLayout: (_) => pdfBytes);
    } catch (e) {
      Get.snackbar('خطأ', 'فشل في توليد الشهادة: $e');
    }
  }

  Future<void> _sharePdf() async {
    final cert = _certificate!;
    if (cert.downloadUrl != null && cert.downloadUrl!.isNotEmpty) {
      Get.find<CertificatesController>().shareCertificate(cert.id);
      return;
    }
    try {
      final pdfBytes = await _generatePdf();
      await Printing.sharePdf(bytes: pdfBytes, filename: 'certificate_${cert.id}.pdf');
    } catch (e) {
      Get.snackbar('خطأ', 'فشل في مشاركة الشهادة: $e');
    }
  }
}
