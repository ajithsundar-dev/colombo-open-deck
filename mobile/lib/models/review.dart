// Layer:   Model
// Purpose: A review or private trip note about a stop.

import '../core/app_config.dart';

/// A public review or a private trip note about a stop.
class Review {
  const Review({
    required this.id,
    required this.stopId,
    required this.userId,
    required this.userName,
    required this.rating,
    required this.title,
    this.note = '',
    this.visitedOn,
    this.isPrivate = false,
    this.pendingSync = false,
    this.createdAt,
  });

  final String id;
  final String stopId;
  final String userId;
  final String userName;
  final int rating;
  final String title;
  final String note;
  final String? visitedOn;
  final bool isPrivate;
  final bool pendingSync;
  final String? createdAt;

  bool get isLocal => id.startsWith(AppConfig.localIdPrefix);

  Map<String, dynamic> toRequestJson() => {
        'stopId': stopId,
        'rating': rating,
        'title': title,
        'note': note,
        if (visitedOn != null) 'visitedOn': visitedOn,
        'isPrivate': isPrivate,
      };

  factory Review.fromJson(Map<String, dynamic> json) => Review(
        id: json['id'] as String,
        stopId: json['stopId'] as String? ?? '',
        userId: json['userId'] as String? ?? '',
        userName: json['userName'] as String? ?? 'Traveller',
        rating: (json['rating'] as num?)?.toInt() ?? 0,
        title: json['title'] as String? ?? '',
        note: json['note'] as String? ?? '',
        visitedOn: json['visitedOn'] as String?,
        isPrivate: json['isPrivate'] as bool? ?? false,
        pendingSync: json['pendingSync'] as bool? ?? false,
        createdAt: json['createdAt'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'userName': userName,
        'pendingSync': pendingSync,
        'createdAt': createdAt,
        ...toRequestJson(),
      };
}
