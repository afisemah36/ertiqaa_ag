import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/certificate.dart';

class CertificateModel extends Certificate {
  const CertificateModel({
    required super.id,
    required super.formationId,
    required super.formationTitle,
    required super.studentName,
    required super.issuedAt,
    super.downloadUrl,
    super.finalGrade,
    super.certificateNumber,
  });

  factory CertificateModel.fromJson(Map<String, dynamic> json) {
    double? finalGrade;
    if (json['final_grade'] != null) {
      if (json['final_grade'] is num) {
        finalGrade = (json['final_grade'] as num).toDouble();
      } else if (json['final_grade'] is String) {
        finalGrade = double.tryParse(json['final_grade'] as String);
      }
    }

    return CertificateModel(
      id: json['id'] as String,
      formationId: json['formation_id'] as String,
      formationTitle: json['formation_title'] as String? ?? '',
      studentName: json['student_name'] as String? ?? '',
      issuedAt: json['issued_at'] != null
          ? DateTime.parse(json['issued_at'])
          : DateTime.now(),
      downloadUrl: json['pdf_url'] as String?,
      finalGrade: finalGrade,
      certificateNumber: json['certificate_number'] as String?,
    );
  }
}

abstract class CertificateRemoteDataSource {
  Future<List<CertificateModel>> getCertificates();
  Future<CertificateModel> generateCertificate(String formationId);
}

class CertificateRemoteDataSourceImpl implements CertificateRemoteDataSource {
  final ApiClient _apiClient;

  CertificateRemoteDataSourceImpl({ApiClient? apiClient}) 
      : _apiClient = apiClient ?? ApiClient();

  @override
  Future<List<CertificateModel>> getCertificates() async {
    final response = await _apiClient.get(ApiEndpoints.certificates);

    final data = response.data;
    if (data['success'] != true) {
      return [];
    }

    return (data['data']['certificates'] as List)
        .map((json) => CertificateModel.fromJson(json))
        .toList();
  }

  @override
  Future<CertificateModel> generateCertificate(String formationId) async {
    // Certificates are generated automatically when completing a formation
    throw UnimplementedError('Certificates are generated automatically');
  }
}
