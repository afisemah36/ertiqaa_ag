import 'package:flutter/foundation.dart';
import '../network/api_client.dart';
import '../network/api_endpoints.dart';

/// Résultat de la résolution du PDF d'une séance.
class SeancePdfResult {
  final String pdfUrl;
  final int startPage;
  final int totalPages;
  final bool wasExtracted;

  const SeancePdfResult({
    required this.pdfUrl,
    required this.startPage,
    required this.totalPages,
    required this.wasExtracted,
  });
}

/// Service pour obtenir l'URL PDF correcte d'une séance.
///
/// NOUVELLE LOGIQUE (pré-extraction) :
///   1. Si [extractedPdfUrl] est fourni (pré-extrait en DB) → l'utilise directement
///   2. Sinon, si une plage de pages est définie → appelle GET /seances/{id}/pdf (GS)
///   3. Sinon → fallback sur le PDF complet
class SeancePdfService {
  final ApiClient _api = ApiClient();

  Future<SeancePdfResult?> resolve({
    required String seanceId,
    int? startPage,
    int? endPage,
    String? extractedPdfUrl, // ← NOUVEAU : URL du PDF pré-extrait (depuis la DB)
    String? fallbackUrl,
  }) async {
    debugPrint('╔══ [SeancePdfService.resolve]');
    debugPrint('║  seanceId       : $seanceId');
    debugPrint('║  extractedPdfUrl: $extractedPdfUrl');
    debugPrint('║  startPage      : $startPage');
    debugPrint('║  endPage        : $endPage');
    debugPrint('║  fallbackUrl    : $fallbackUrl');

    // ── Priorité 1 : PDF pré-extrait disponible → accès direct, pas d'API ───
    if (extractedPdfUrl != null && extractedPdfUrl.isNotEmpty) {
      debugPrint('║  → PDF pré-extrait disponible → accès direct');
      debugPrint('╚══ [SeancePdfService] ✅ PDF pré-extrait utilisé');
      final pages = (startPage != null && endPage != null && endPage >= startPage)
          ? endPage - startPage + 1
          : 0;
      return SeancePdfResult(
        pdfUrl: extractedPdfUrl,
        startPage: 1,       // le PDF extrait commence toujours à la page 1
        totalPages: pages,
        wasExtracted: true,
      );
    }

    // ── Priorité 2 : plage définie → appel API /seances/{id}/pdf (GS) ───────
    final hasRange = startPage != null &&
        endPage != null &&
        startPage > 0 &&
        endPage >= startPage;

    if (hasRange) {
      final endpoint = ApiEndpoints.seancePdf(seanceId);
      debugPrint('║  → Appel API : GET $endpoint');
      try {
        final response = await _api.get(endpoint);

        if (response.data != null && response.data['success'] == true) {
          final data = response.data['data'] as Map<String, dynamic>;
          final pdfUrl = data['pdf_url']?.toString() ?? '';

          debugPrint('║  ← pdf_url  : $pdfUrl');
          debugPrint('║  ← pages    : ${data['pages']}');
          debugPrint('║  ← cached   : ${data['cached']}');
          debugPrint('║  ← source   : ${data['source']}');

          if (pdfUrl.isNotEmpty) {
            debugPrint('╚══ [SeancePdfService] ✅ PDF extrait via API');
            return SeancePdfResult(
              pdfUrl: pdfUrl,
              startPage: 1,
              totalPages: (data['pages'] as num?)?.toInt() ??
                  (endPage! - startPage! + 1),
              wasExtracted: true,
            );
          }
        }
        debugPrint('║  ⚠️  Réponse API invalide ou pdf_url vide');
      } catch (e, stack) {
        debugPrint('║  ❌ EXCEPTION API: $e');
        debugPrint('║     Stack: $stack');
      }
    }

    // ── Priorité 3 : fallback sur le PDF complet ──────────────────────────────
    if (fallbackUrl != null && fallbackUrl.isNotEmpty) {
      debugPrint('║  → Fallback PDF complet : $fallbackUrl');
      debugPrint('╚══ [SeancePdfService] ⚠️  PDF complet utilisé (fallback)');
      return SeancePdfResult(
        pdfUrl: fallbackUrl,
        startPage: startPage ?? 1,
        totalPages: 0,
        wasExtracted: false,
      );
    }

    debugPrint('╚══ [SeancePdfService] ❌ Aucune URL disponible');
    return null;
  }
}