import 'package:devsync/core/routing/app_routes.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// Displays native heads-up notifications on Android/iOS and creates the high-importance FCM channel.
class LocalNotificationsService {
  LocalNotificationsService({required this.navigatorKey});

  static const String channelId = 'devsync_notifications';
  static const String channelName = 'DevSync Notifications';
  static const String channelDescription =
      'Real-time chat messages, team invitations, and project updates.';

  final GlobalKey<NavigatorState> navigatorKey;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  int _nextId = 1000;

  static bool get isSupportedPlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  // Initialize plugin, register Android high-importance channel, and request Android 13+ permission.
  Future<void> init() async {
    if (_initialized || !isSupportedPlatform) return;
    _initialized = true;

    try {
      const androidSettings = AndroidInitializationSettings('ic_stat_devsync');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: androidSettings,
          iOS: darwinSettings,
        ),
        onDidReceiveNotificationResponse: _onNotificationTap,
      );

      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            channelId,
            channelName,
            description: channelDescription,
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          ),
        );
        await androidPlugin.requestNotificationsPermission();
      }
    } catch (_) {
      _initialized = false;
    }
  }

  // Show a native heads-up system notification with sound and tap-to-open route payload.
  Future<void> show({
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!isSupportedPlatform) return;
    if (!_initialized) await init();
    if (title.trim().isEmpty && body.trim().isEmpty) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        icon: 'ic_stat_devsync',
        color: Color(0xFF315BDB),
        largeIcon: DrawableResourceAndroidBitmap('devsync_logo_notif'),
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    final id = _nextId++;
    final safeTitle = title.trim().isNotEmpty ? title.trim() : 'DevSync';
    final safeBody = body.trim();

    try {
      await _plugin.show(
        id: id,
        title: safeTitle,
        body: safeBody,
        notificationDetails: details,
        payload: payload,
      );
    } catch (_) {
      // Fallback without largeIcon if drawable lookup fails on any device.
      try {
        const fallback = NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDescription,
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
            icon: 'ic_stat_devsync',
            color: Color(0xFF315BDB),
          ),
        );
        await _plugin.show(
          id: id,
          title: safeTitle,
          body: safeBody,
          notificationDetails: fallback,
          payload: payload,
        );
      } catch (_) {}
    }
  }

  void _onNotificationTap(NotificationResponse response) {
    final route = (response.payload ?? '').trim();
    final target = route.isNotEmpty ? route : AppRoutes.notifications;
    navigatorKey.currentState?.pushNamed(target);
  }
}
