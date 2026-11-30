import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:devsync/core/routing/app_routes.dart';
import 'package:devsync/core/services/firebase/firebase_auth_service.dart';
import 'package:devsync/core/services/firebase/firebase_constants.dart';
import 'package:devsync/core/services/firebase/firestore_service.dart';
import 'package:devsync/core/services/firebase/local_notifications_service.dart';
import 'package:devsync/core/shared/feedback/app_feedback.dart';
import 'package:devsync/features/notifications/data/models/app_notification.dart';
import 'package:devsync/features/notifications/data/repositories/notifications_repository.dart';
import 'package:devsync/features/notifications/presentation/utils/notification_navigator.dart';
import 'package:devsync/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

// Top-level background handler required by Firebase Cloud Messaging on Android/iOS.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (_) {}
}

// Manages FCM permissions, device token persistence in users/{uid}.fcmTokens, live foreground banners, and push navigation.
class PushNotificationsService {
  PushNotificationsService({
    required FirestoreService firestoreService,
    required FirebaseAuthService authService,
    required NotificationsRepository notificationsRepository,
    required LocalNotificationsService localNotifications,
    required this.navigatorKey,
  }) : _firestore = firestoreService,
       _auth = authService,
       _notificationsRepo = notificationsRepository,
       _localNotifications = localNotifications;

  final FirestoreService _firestore;
  final FirebaseAuthService _auth;
  final NotificationsRepository _notificationsRepo;
  final LocalNotificationsService _localNotifications;
  final GlobalKey<NavigatorState> navigatorKey;

  StreamSubscription<String>? _tokenSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedSub;
  StreamSubscription<List<AppNotification>>? _inAppSub;
  final Set<String> _seenNotificationIds = <String>{};
  bool _initialBatchLoaded = false;
  String? _startedUid;
  String? _currentToken;

  static bool get isSupportedPlatform {
    if (kIsWeb) return true;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  // Register background handler safely on supported mobile platforms.
  static void registerBackgroundHandler() {
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    }
  }

  // Initialize live in-app banners + FCM permissions, token persistence, and push listeners.
  Future<void> start() async {
    final uid = _auth.currentUserId;
    if (uid == null || _startedUid == uid) return;
    dispose();
    _startedUid = uid;
    _seenNotificationIds.clear();
    _initialBatchLoaded = false;

    await _localNotifications.init();

    // Show a live notification whenever a new unread notification arrives in Firestore while the app is open.
    _inAppSub = _notificationsRepo.watchMyNotifications().listen((items) {
      if (!_initialBatchLoaded) {
        _initialBatchLoaded = true;
        for (final n in items) {
          _seenNotificationIds.add(n.id);
        }
        return;
      }
      for (final n in items) {
        if (_seenNotificationIds.add(n.id) && !n.isRead) {
          _presentForegroundNotification(
            title: n.title,
            body: n.body,
            payload: NotificationNavigator.encodePayload(
              type: n.type.name,
              targetId: n.targetId,
              targetRoute: n.targetRoute,
            ),
          );
        }
      }
    });

    if (!isSupportedPlatform) return;

    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;

      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      final vapidKey = kIsWeb ? dotenv.env['FCM_VAPID_KEY']?.trim() : null;
      if (!kIsWeb || (vapidKey != null && vapidKey.isNotEmpty)) {
        final token = await messaging.getToken(vapidKey: vapidKey);
        if (token != null && token.isNotEmpty) {
          await _saveToken(token);
        }
      }

      _tokenSub = messaging.onTokenRefresh.listen(_saveToken);
      _foregroundSub = FirebaseMessaging.onMessage.listen(_onForegroundMessage);
      _openedSub = FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpened);

      final initial = await messaging.getInitialMessage();
      if (initial != null) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _onMessageOpened(initial),
        );
      }
    } catch (_) {}
  }

  Future<void> _saveToken(String token) async {
    _currentToken = token;
    final uid = _auth.currentUserId;
    if (uid == null || token.trim().isEmpty) return;
    try {
      await _firestore.setDocument(
        collectionPath: FirebaseConstants.usersCollection,
        docId: uid,
        data: {
          'fcmTokens': FieldValue.arrayUnion([token]),
          'lastFcmTokenUpdatedAt': _firestore.serverTimestamp,
        },
        merge: true,
      );
    } catch (_) {}
  }

  // Remove this device's FCM token from Firestore before sign-out.
  Future<void> removeCurrentToken() async {
    final uid = _auth.currentUserId;
    final token = _currentToken;
    if (uid == null || token == null || token.isEmpty) return;
    try {
      await _firestore.setDocument(
        collectionPath: FirebaseConstants.usersCollection,
        docId: uid,
        data: {
          'fcmTokens': FieldValue.arrayRemove([token]),
        },
        merge: true,
      );
    } catch (_) {}
  }

  void _presentForegroundNotification({
    required String title,
    required String body,
    String payload = '',
  }) {
    if (title.isEmpty && body.isEmpty) return;
    if (LocalNotificationsService.isSupportedPlatform) {
      unawaited(
        _localNotifications.show(
          title: title,
          body: body,
          payload: payload,
        ),
      );
      return;
    }
    final ctx = navigatorKey.currentContext;
    if (ctx == null || !ctx.mounted) return;
    AppFeedback.show(
      ctx,
      title: title.isNotEmpty ? title : 'DevSync',
      message: body.isNotEmpty ? body : title,
      type: AppFeedbackType.info,
    );
  }

  void _onForegroundMessage(RemoteMessage message) {
    final title =
        message.notification?.title ?? message.data['title']?.toString() ?? '';
    final body =
        message.notification?.body ?? message.data['body']?.toString() ?? '';
    final payload = NotificationNavigator.encodePayload(
      type: (message.data['type'] ?? '').toString().trim(),
      targetId: (message.data['targetId'] ?? '').toString().trim(),
      targetRoute: (message.data['targetRoute'] ?? AppRoutes.notifications)
          .toString()
          .trim(),
    );
    _presentForegroundNotification(
      title: title,
      body: body,
      payload: payload,
    );
  }

  void _onMessageOpened(RemoteMessage message) {
    final payload = NotificationNavigator.encodePayload(
      type: (message.data['type'] ?? '').toString().trim(),
      targetId: (message.data['targetId'] ?? '').toString().trim(),
      targetRoute: (message.data['targetRoute'] ?? AppRoutes.notifications)
          .toString()
          .trim(),
    );
    NotificationNavigator.openFromPayload(navigatorKey.currentState, payload);
  }

  void dispose() {
    _inAppSub?.cancel();
    _inAppSub = null;
    _tokenSub?.cancel();
    _tokenSub = null;
    _foregroundSub?.cancel();
    _foregroundSub = null;
    _openedSub?.cancel();
    _openedSub = null;
    _startedUid = null;
  }
}
