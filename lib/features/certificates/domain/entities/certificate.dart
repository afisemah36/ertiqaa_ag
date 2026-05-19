import 'package:flutter/foundation.dart';

@immutable
class Certificate {
  final String id;
  final String formationId;
  final String formationTitle;
  final String studentName;
  final DateTime issuedAt;
  final String? downloadUrl;
  final double? finalGrade;
  final String certificateNumber;

  const Certificate({
    required this.id,
    required this.formationId,
    required this.formationTitle,
    required this.studentName,
    required this.issuedAt,
    this.downloadUrl,
    this.finalGrade,
    String? certificateNumber,
  }) : certificateNumber = certificateNumber ?? id;
}

