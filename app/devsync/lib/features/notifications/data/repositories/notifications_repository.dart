import 'dart:async';

import 'package:devsync/core/networking/api/end_points.dart';
import 'package:devsync/core/services/firebase/firebase_auth_service.dart';
import 'package:devsync/core/services/firebase/firebase_constants.dart';
import 'package:devsync/core/services/firebase/firestore_service.dart';
import 'package:devsync/features/notifications/data/models/app_notification.dart';
import 'package:dio/dio.dart';

// Real-time Firestore repository for per-user notifications respecting user preferences.
class NotificationsRepository {
  NotificationsRepository({
    required FirestoreService firestoreService,
    required FirebaseAuthService authService,
    Dio? dio,
  }) : _firestore = firestoreService,
       _auth = authService,
       _dio = dio;

  static const notificationsSubcollection = 'notifications';

  final FirestoreService _firestore;
  final FirebaseAuthService _auth;
  final Dio? _dio;

  String? _cachedUid;
  Stream<List<AppNotification>>? _cachedStream;
  List<AppNotification>? _lastItems;

  String _pathFor(String uid) =>
      '${FirebaseConstants.usersCollection}/$uid/$notificationsSubcollection';

  List<AppNotification> get lastNotifications => _lastItems ?? const [];

  Stream<List<AppNotification>> _ensureStream(String uid) {
    if (_cachedUid != uid || _cachedStream == null) {
      _cachedUid = uid;
      _lastItems = null;
      _cachedStream = _firestore
          .collectionStream(collectionPath: _pathFor(uid))
          .map((docs) {
            final list = docs.map(AppNotification.fromFirestore).toList();
            list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            _lastItems = list;
            return list;
          })
          .asBroadcastStream();
    }
    return _cachedStream!;
  }

  // Cached broadcast stream of the signed-in user's notifications, replaying the latest snapshot.
  Stream<List<AppNotification>> watchMyNotifications() async* {
    final uid = _auth.currentUserId;
    if (uid == null) {
      yield const <AppNotification>[];
      return;
    }
    final stream = _ensureStream(uid);
    if (_lastItems != null) {
      yield _lastItems!;
    }
    yield* stream;
  }

  // Send a notification to another user if their settings allow that category.
  Future<void> sendNotification({
    required String recipientId,
    required AppNotificationType type,
    required String title,
    required String body,
    String senderName = '',
    String targetRoute = '',
    String targetId = '',
  }) async {
    final myUid = _auth.currentUserId;
    if (recipientId.trim().isEmpty || recipientId == myUid) return;

    try {
      // Respect recipient's notification preferences from Settings.
      final userDoc = await _firestore.getDocument(
        collectionPath: FirebaseConstants.usersCollection,
        docId: recipientId,
      );
      final rawSettings = userDoc?['settings'];
      if (rawSettings is Map && !_isAllowedBySettings(type, rawSettings)) {
        return;
      }

      final cleanTitle = title.trim();
      final cleanBody = body.trim();
      final cleanSender = senderName.trim();

      await _firestore.addDocument(
        collectionPath: _pathFor(recipientId),
        data: {
          'type': type.name,
          'title': cleanTitle,
          'body': cleanBody,
          'senderName': cleanSender,
          'targetRoute': targetRoute,
          'targetId': targetId,
          'isRead': false,
          'createdAt': _firestore.serverTimestamp,
        },
      );

      // Dispatch background push notification via n8n webhook if configured.
      final rawTokens = userDoc?['fcmTokens'];
      final tokens = rawTokens is List
          ? rawTokens
                .map((e) => e.toString().trim())
                .where((t) => t.isNotEmpty)
                .toList()
          : const <String>[];
      if (tokens.isNotEmpty) {
        unawaited(
          _dispatchPushViaN8n(
            tokens: tokens,
            type: type.name,
            title: cleanTitle,
            body: cleanBody,
            senderName: cleanSender,
            targetRoute: targetRoute,
            targetId: targetId,
          ),
        );
      }
    } catch (_) {}
  }

  Future<void> _dispatchPushViaN8n({
    required List<String> tokens,
    required String type,
    required String title,
    required String body,
    required String senderName,
    required String targetRoute,
    required String targetId,
  }) async {
    final dio = _dio;
    final url = ApiKey.n8nPushWebhookUrl;
    if (dio == null || url.isEmpty) return;

    final secret = ApiKey.n8nWebhookSecret;
    try {
      await dio.post<void>(
        url,
        data: {
          'tokens': tokens,
          'type': type,
          'title': title,
          'body': body,
          'senderName': senderName,
          'targetRoute': targetRoute,
          'targetId': targetId,
        },
        options: Options(
          sendTimeout: const Duration(seconds: 6),
          receiveTimeout: const Duration(seconds: 6),
          headers: {
            'Content-Type': 'application/json',
            if (secret.isNotEmpty) 'x-webhook-secret': secret,
          },
        ),
      );
    } catch (_) {}
  }

  bool _isAllowedBySettings(AppNotificationType type, Map settings) {
    return switch (type) {
      AppNotificationType.invitation ||
      AppNotificationType.joinRequest ||
      AppNotificationType.requestAccepted =>
        settings['notifyInvitations'] != false,
      AppNotificationType.taskAssigned ||
      AppNotificationType.taskReviewed => settings['notifyTasks'] != false,
      AppNotificationType.mention ||
      AppNotificationType.directMessage =>
        settings['notifyChatMentions'] != false,
      AppNotificationType.community => settings['notifyCommunity'] != false,
    };
  }

  // Mark a single notification as read.
  Future<void> markAsRead(String notifId) async {
    final uid = _auth.currentUserId;
    if (uid == null || notifId.isEmpty) return;
    try {
      await _firestore.updateDocument(
        collectionPath: _pathFor(uid),
        docId: notifId,
        data: {'isRead': true},
      );
    } catch (_) {}
  }

  // Mark all unread notifications as read.
  Future<void> markAllAsRead() async {
    final uid = _auth.currentUserId;
    if (uid == null) return;
    final unread = lastNotifications.where((n) => !n.isRead).toList();
    for (final n in unread) {
      await markAsRead(n.id);
    }
  }

  // Delete a single notification.
  Future<void> deleteNotification(String notifId) async {
    final uid = _auth.currentUserId;
    if (uid == null || notifId.isEmpty) return;
    try {
      await _firestore.deleteDocument(
        collectionPath: _pathFor(uid),
        docId: notifId,
      );
    } catch (_) {}
  }

  // Clear all notifications for the current user.
  Future<void> clearAll() async {
    final uid = _auth.currentUserId;
    if (uid == null) return;
    final copy = List<AppNotification>.from(lastNotifications);
    for (final n in copy) {
      await deleteNotification(n.id);
    }
  }
}
