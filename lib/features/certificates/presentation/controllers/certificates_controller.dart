import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher_string.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/certificate.dart';
import '../../domain/repositories/certificate_repository.dart';

class CertificatesController extends GetxController {
  final CertificateRepository repository;
  CertificatesController({required this.repository});

  final RxList<Certificate> certificates = <Certificate>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isDownloading = false.obs;
  final RxString downloadingId = ''.obs;
  final RxBool isRequesting = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadCertificates();
  }

  Future<void> loadCertificates() async {
    isLoading.value = true;
    final result = await repository.getCertificates();
    result.fold((f) => null, (data) => certificates.value = data);
    isLoading.value = false;
  }

  /// Demander la génération d'un certificat pour une formation terminée
  Future<void> requestCertificate(String formationId) async {
    try {
      isRequesting.value = true;

      print('📄 Requesting certificate for formation: $formationId');

      final apiClient = ApiClient();
      final response = await apiClient.post(
        '/certificates/generate',
        data: {'formation_id': formationId},
      );

      print('📄 Response: ${response.data}');

      if (response.data['success'] == true) {
        Get.snackbar(
          'تم ✓',
          'تم إنشاء الشهادة بنجاح',
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900,
        );

        // Recharger les certificats
        await loadCertificates();

        // Rediriger automatiquement vers la page des certificats
        Get.toNamed('/certificates');
      } else {
        final message = response.data['message']?.toString() ?? '';
        _handleCertError(message);
      }
    } catch (e) {
      print('📄 Error: $e');
      // Extract message from DioException body if available
      String message = '';
      if (e is DioException && e.response?.data != null) {
        message = e.response?.data?['message']?.toString() ?? '';
      }
      if (message.isEmpty) message = e.toString();
      _handleCertError(message);
    } finally {
      isRequesting.value = false;
    }
  }

  /// Affiche une alerte adaptée selon le type d'erreur de génération de certificat
  void _handleCertError(String message) {
    // Detect "not completed yet" error with progress info
    final isIncomplete = message.toLowerCase().contains('not completed') ||
        message.toLowerCase().contains('progress');

    if (isIncomplete) {
      // Extract percentage e.g. "Progress: 12%"
      String progressText = '';
      final match = RegExp(r'(\d+(?:\.\d+)?)%').firstMatch(message);
      if (match != null) {
        final pct = double.tryParse(match.group(1) ?? '0')?.toStringAsFixed(0);
        progressText = ' ($pct%)';
      }

      Get.dialog(
        AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.hourglass_empty, color: Colors.orange.shade700, size: 24),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'الدورة لم تكتمل بعد',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'تقدمك الحالي${progressText.isNotEmpty ? progressText : ''}',
                style: TextStyle(
                  color: Colors.orange.shade700,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'يجب إتمام جميع مقررات الدورة أولاً قبل طلب الشهادة.',
                style: TextStyle(fontSize: 14, height: 1.6),
              ),
              if (progressText.isNotEmpty) ...[
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (double.tryParse(
                              RegExp(r'(\d+(?:\.\d+)?)').firstMatch(progressText)?.group(1) ?? '0',
                            ) ?? 0) / 100,
                    backgroundColor: Colors.grey.shade200,
                    color: Colors.orange.shade500,
                    minHeight: 10,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Get.back(),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange.shade600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('حسناً، سأكمل الدراسة'),
            ),
          ],
        ),
      );
    } else {
      // Generic error
      Get.snackbar(
        'خطأ',
        message.isNotEmpty ? message : 'فشل في إنشاء الشهادة',
        backgroundColor: Colors.orange.shade100,
        colorText: Colors.orange.shade900,
      );
    }
  }


  Future<void> downloadCertificate(String id) async {
    try {
      downloadingId.value = id;
      isDownloading.value = true;
      
      print('📄 Starting download for certificate: $id');
      
      // Appeler l'API pour obtenir l'URL du PDF
      final apiClient = ApiClient();
      final response = await apiClient.get('${ApiEndpoints.certificates}/$id/download');
      
      print('📄 API Response: ${response.data}');
      
      if (response.data['success'] != true) {
        Get.snackbar('خطأ', 'فشل في الحصول على رابط التحميل');
        return;
      }
      
      final downloadUrl = response.data['data']['download_url'] as String?;
      print('📄 Download URL: $downloadUrl');
      
      if (downloadUrl == null) {
        Get.snackbar('خطأ', 'رابط التحميل غير متوفر');
        return;
      }
      
      // Pour le web, ouvrir directement l'URL
      if (GetPlatform.isWeb) {
        print('📄 Opening URL in web...');
        // Utiliser url_launcher pour ouvrir le PDF dans un nouvel onglet
        await launchUrlString(downloadUrl, mode: LaunchMode.externalApplication);
        Get.snackbar('تم ✓', 'تم فتح الشهادة في علامة تبويب جديدة');
        return;
      }
      
      // Pour mobile, télécharger le fichier
      print('📄 Downloading to device...');
      final dir = await getApplicationDocumentsDirectory();
      final filename = 'certificate_$id.pdf';
      final filepath = '${dir.path}/$filename';
      
      print('📄 Saving to: $filepath');
      
      await createSecureDio().download(downloadUrl, filepath);
      
      print('📄 Download complete!');
      
      Get.snackbar(
        'تم التحميل ✓',
        'تم تحميل الشهادة بنجاح',
        duration: const Duration(seconds: 3),
      );
      
      // Ouvrir le fichier
      await OpenFilex.open(filepath);
      
    } catch (e) {
      print('📄 Error: $e');
      Get.snackbar('خطأ', 'فشل في تحميل الشهادة: $e');
    } finally {
      isDownloading.value = false;
      downloadingId.value = '';
    }
  }

  Future<void> shareCertificate(String id) async {
    try {
      downloadingId.value = id;
      isDownloading.value = true;
      
      // Vérifier si le fichier existe déjà
      final dir = await getApplicationDocumentsDirectory();
      final filename = 'certificate_$id.pdf';
      final filepath = '${dir.path}/$filename';
      final file = File(filepath);
      
      if (!await file.exists()) {
        // Télécharger d'abord
        final apiClient = ApiClient();
        final response = await apiClient.get('${ApiEndpoints.certificates}/$id/download');
        
        if (response.data['success'] != true) {
          Get.snackbar('خطأ', 'فشل في الحصول على الشهادة');
          return;
        }
        
        final downloadUrl = response.data['data']['download_url'] as String?;
        if (downloadUrl != null) {
          await createSecureDio().download(downloadUrl, filepath);
        }
      }
      
      // Partager le fichier
      await Share.shareXFiles(
        [XFile(filepath)],
        text: 'شهادة إتمام من منصة ارتقاء',
      );
      
    } catch (e) {
      Get.snackbar('خطأ', 'فشل في مشاركة الشهادة');
    } finally {
      isDownloading.value = false;
      downloadingId.value = '';
    }
  }
}

