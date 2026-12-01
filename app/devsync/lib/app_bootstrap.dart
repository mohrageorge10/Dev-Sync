import 'package:devsync/core/database/cache.dart';
import 'package:devsync/core/di/setup_locator.dart';
import 'package:devsync/core/routing/app_router.dart';
import 'package:devsync/core/services/firebase/push_notifications_service.dart';
import 'package:devsync/core/theme/app_theme.dart';
import 'package:devsync/core/theme/theme_controller.dart';
import 'package:devsync/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

// Resilient startup sequence that never blocks runApp on release builds.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {}

  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ).timeout(const Duration(seconds: 8));
    }
  } catch (_) {}

  try {
    PushNotificationsService.registerBackgroundHandler();
  } catch (_) {}

  try {
    await CacheHelper.init();
    ThemeController.instance.load();
  } catch (_) {}

  setupLocator();
}

class DevSyncApp extends StatelessWidget {
  const DevSyncApp({super.key, required this.initialRoute});

  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.instance,
      builder: (_, themeMode, _) => MaterialApp(
        navigatorKey: appNavigatorKey,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        themeAnimationDuration: const Duration(milliseconds: 280),
        themeAnimationCurve: Curves.easeOutCubic,
        debugShowCheckedModeBanner: false,
        initialRoute: initialRoute,
        onGenerateRoute: AppRouter().generateRoute,
      ),
    );
  }
}
