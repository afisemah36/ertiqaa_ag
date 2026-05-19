import 'package:flutter/foundation.dart';
import 'progress_entities.dart';

/// Course Entity (Chapter within a Formation)
@immutable
class Course {
  final String id;
  final String formationId;
  final String title;
  final String? description;
  final int orderIndex;
  final List<Session> sessions;
  final bool isCompleted;
  final int totalSessions;
  final int completedSessions;

  const Course({
    required this.id,
    required this.formationId,
    required this.title,
    this.description,
    required this.orderIndex,
    this.sessions = const [],
    this.isCompleted = false,
    this.totalSessions = 0,
    this.completedSessions = 0,
  });

  double get progressPercentage {
    if (totalSessions == 0) return 0;
    // Toujours limiter entre 0 et 100%
    return ((completedSessions / totalSessions) * 100).clamp(0.0, 100.0);
  }
}

/// Session Material Entity (PDF, Video, Audio)
@immutable
class SessionMaterial {
  final String id;
  final String sessionId;
  final String type; // 'pdf', 'video', 'audio'
  final String title;
  final String url;
  final String? thumbnail;
  final int? durationSeconds; // For video/audio
  final int? fileSize; // In bytes
  final bool isDownloaded;

  const SessionMaterial({
    required this.id,
    required this.sessionId,
    required this.type,
    required this.title,
    required this.url,
    this.thumbnail,
    this.durationSeconds,
    this.fileSize,
    this.isDownloaded = false,
  });

  String get formattedDuration {
    if (durationSeconds == null) return '';
    final minutes = durationSeconds! ~/ 60;
    final seconds = durationSeconds! % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String get formattedFileSize {
    if (fileSize == null) return '';
    if (fileSize! < 1024) return '$fileSize B';
    if (fileSize! < 1024 * 1024) return '${(fileSize! / 1024).toStringAsFixed(1)} KB';
    return '${(fileSize! / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
