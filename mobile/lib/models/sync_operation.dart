// Layer:   Model
// Purpose: One offline write waiting in the sync queue.

/// A write made while offline, waiting in the Hive queue to be sent to the API.
enum SyncEntity { booking, review }

enum SyncAction { create, update, delete }

class SyncOperation {
  const SyncOperation({
    required this.id,
    required this.entity,
    required this.action,
    required this.entityId,
    required this.payload,
    required this.createdAt,
    this.attempts = 0,
  });

  final String id;
  final SyncEntity entity;
  final SyncAction action;

  /// Local id for creates, server id for updates and deletes.
  final String entityId;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final int attempts;

  SyncOperation copyWith({Map<String, dynamic>? payload, int? attempts}) => SyncOperation(
        id: id,
        entity: entity,
        action: action,
        entityId: entityId,
        payload: payload ?? this.payload,
        createdAt: createdAt,
        attempts: attempts ?? this.attempts,
      );

  factory SyncOperation.fromJson(Map<String, dynamic> json) => SyncOperation(
        id: json['id'] as String,
        entity: SyncEntity.values.byName(json['entity'] as String),
        action: SyncAction.values.byName(json['action'] as String),
        entityId: json['entityId'] as String,
        payload: Map<String, dynamic>.from(json['payload'] as Map),
        createdAt: DateTime.parse(json['createdAt'] as String),
        attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'entity': entity.name,
        'action': action.name,
        'entityId': entityId,
        'payload': payload,
        'createdAt': createdAt.toIso8601String(),
        'attempts': attempts,
      };
}
