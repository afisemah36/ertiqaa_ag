import 'package:flutter/foundation.dart';

/// Phase Entity - Groups sessions into learning phases
/// Used in Batch and Session training types
@immutable
class Phase {
  final String id;
  final String formationId;
  final String title;
  final String? description;
  final int orderIndex;
  final List<String> sessionIds;
  final String? phaseTestId;
  final bool isCompleted;
  final bool isLocked;
  final DateTime? completedAt;

  const Phase({
    required this.id,
    required this.formationId,
    required this.title,
    this.description,
    required this.orderIndex,
    required this.sessionIds,
    this.phaseTestId,
    this.isCompleted = false,
    this.isLocked = true,
    this.completedAt,
  });

  /// Number of sessions in this phase
  int get sessionCount => sessionIds.length;

  /// Create a copy with updated fields
  Phase copyWith({
    String? id,
    String? formationId,
    String? title,
    String? description,
    int? orderIndex,
    List<String>? sessionIds,
    String? phaseTestId,
    bool? isCompleted,
    bool? isLocked,
    DateTime? completedAt,
  }) {
    return Phase(
      id: id ?? this.id,
      formationId: formationId ?? this.formationId,
      title: title ?? this.title,
      description: description ?? this.description,
      orderIndex: orderIndex ?? this.orderIndex,
      sessionIds: sessionIds ?? this.sessionIds,
      phaseTestId: phaseTestId ?? this.phaseTestId,
      isCompleted: isCompleted ?? this.isCompleted,
      isLocked: isLocked ?? this.isLocked,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Phase && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
