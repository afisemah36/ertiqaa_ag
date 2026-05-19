import 'package:flutter/foundation.dart';

/// Material Types - أنواع المواد
enum MaterialType {
  pdf,    // ملف PDF
  video,  // فيديو
  audio,  // صوت
}

/// Session Material Entity - كيان مادة المقرر
/// Represents resources attached to a session (PDFs, videos, audios)
@immutable
class SessionMaterial {
  final String id;
  final String sessionId;
  final MaterialType type;
  final String title;
  final String url;
  final bool isPrimary;       // Primary PDF opens by default
  final int orderIndex;
  final bool isViewed;
  final int? durationSeconds; // For video/audio
  final int? fileSizeBytes;

  const SessionMaterial({
    required this.id,
    required this.sessionId,
    required this.type,
    required this.title,
    required this.url,
    this.isPrimary = false,
    required this.orderIndex,
    this.isViewed = false,
    this.durationSeconds,
    this.fileSizeBytes,
  });

  /// Get type label in Arabic
  String get typeLabel {
    switch (type) {
      case MaterialType.pdf:
        return 'ملف PDF';
      case MaterialType.video:
        return 'فيديو';
      case MaterialType.audio:
        return 'صوت';
    }
  }

  /// Get appropriate icon name
  String get iconName {
    switch (type) {
      case MaterialType.pdf:
        return 'picture_as_pdf';
      case MaterialType.video:
        return 'play_circle';
      case MaterialType.audio:
        return 'headphones';
    }
  }

  /// Create a copy with updated fields
  SessionMaterial copyWith({
    String? id,
    String? sessionId,
    MaterialType? type,
    String? title,
    String? url,
    bool? isPrimary,
    int? orderIndex,
    bool? isViewed,
    int? durationSeconds,
    int? fileSizeBytes,
  }) {
    return SessionMaterial(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      type: type ?? this.type,
      title: title ?? this.title,
      url: url ?? this.url,
      isPrimary: isPrimary ?? this.isPrimary,
      orderIndex: orderIndex ?? this.orderIndex,
      isViewed: isViewed ?? this.isViewed,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SessionMaterial && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
