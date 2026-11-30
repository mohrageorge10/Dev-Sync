import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

// Categories of real-time in-app notifications.
enum AppNotificationType {
  invitation,
  joinRequest,
  requestAccepted,
  taskAssigned,
  taskReviewed,
  mention,
  directMessage,
  community,
}

// Notification document stored in users/{uid}/notifications/{id}.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.isRead = false,
    this.senderName = '',
    this.targetRoute = '',
    this.targetId = '',
  });

  final String id;
  final AppNotificationType type;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool isRead;
  final String senderName;
  final String targetRoute;
  final String targetId;

  IconData get icon => switch (type) {
    AppNotificationType.invitation => Icons.group_add_rounded,
    AppNotificationType.joinRequest => Icons.person_add_alt_1_rounded,
    AppNotificationType.requestAccepted => Icons.celebration_rounded,
    AppNotificationType.taskAssigned => Icons.task_alt_rounded,
    AppNotificationType.taskReviewed => Icons.verified_rounded,
    AppNotificationType.mention => Icons.alternate_email_rounded,
    AppNotificationType.directMessage => Icons.chat_bubble_rounded,
    AppNotificationType.community => Icons.hub_rounded,
  };

  bool get isTeamRelated =>
      type == AppNotificationType.invitation ||
      type == AppNotificationType.joinRequest ||
      type == AppNotificationType.requestAccepted ||
      type == AppNotificationType.taskAssigned ||
      type == AppNotificationType.taskReviewed;

  bool get isChatRelated =>
      type == AppNotificationType.mention ||
      type == AppNotificationType.directMessage ||
      type == AppNotificationType.community;

  factory AppNotification.fromFirestore(Map<String, dynamic> map) {
    final rawType = (map['type'] ?? 'invitation').toString();
    final parsedType = AppNotificationType.values.firstWhere(
      (t) => t.name == rawType,
      orElse: () => AppNotificationType.invitation,
    );
    final rawCreated = map['createdAt'];
    DateTime created = DateTime.now();
    if (rawCreated is Timestamp) {
      created = rawCreated.toDate();
    } else if (rawCreated is String) {
      created = DateTime.tryParse(rawCreated) ?? DateTime.now();
    }
    return AppNotification(
      id: (map['id'] ?? '').toString(),
      type: parsedType,
      title: (map['title'] ?? 'Notification').toString(),
      body: (map['body'] ?? '').toString(),
      createdAt: created,
      isRead: map['isRead'] == true,
      senderName: (map['senderName'] ?? '').toString(),
      targetRoute: (map['targetRoute'] ?? '').toString(),
      targetId: (map['targetId'] ?? '').toString(),
    );
  }
}
