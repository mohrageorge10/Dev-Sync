import 'dart:ui';

import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/routing/app_routes.dart';
import 'package:devsync/core/shared/glass/app_glass.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/core/theme/theme_controller.dart';
import 'package:devsync/features/notifications/data/models/app_notification.dart';
import 'package:devsync/features/notifications/data/repositories/notifications_repository.dart';
import 'package:flutter/material.dart';

// Reusable frosted-glass top app bar with Light/Dark toggle and notifications bell.
class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CustomAppBar({
    super.key,
    required this.title,
    this.leading,
    this.showActions = true,
    this.onNotificationTap,
    this.extraActions = const [],
  });

  final String title;
  final Widget? leading;
  final bool showActions;
  final VoidCallback? onNotificationTap;
  final List<Widget> extraActions;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = themeDarkFactor(context);
    final isDark = t >= 0.5;
    return AppBar(
      backgroundColor: c.backgroundPrimary.withValues(
        alpha: lerpDouble(0.72, 0.65, t)!,
      ),
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: const SizedBox.expand(),
        ),
      ),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      leadingWidth: 64,
      leading: leading == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(left: 16),
              child: leading,
            ),
      titleSpacing: 8,
      title: Text(title, style: AppStyles.title16Bold(context)),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 1,
          color: Colors.white.withValues(alpha: lerpDouble(0.75, 0.08, t)!),
        ),
      ),
      actions: [
        ...extraActions,
        if (showActions) ...[
          IconButton(
            tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
            onPressed: () => ThemeController.instance.toggle(),
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              transitionBuilder: (child, anim) => RotationTransition(
                turns: Tween<double>(begin: 0.85, end: 1.0).animate(anim),
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: Icon(
                isDark ? Icons.light_mode_rounded : Icons.dark_mode_outlined,
                key: ValueKey(isDark),
                color: isDark ? c.warning : c.textPrimary,
                size: 21,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _NotificationsBellButton(
              onPressed:
                  onNotificationTap ??
                  () => Navigator.of(context).pushNamed(AppRoutes.notifications),
            ),
          ),
        ],
      ],
    );
  }
}

// Live notifications bell with unread counter badge.
class _NotificationsBellButton extends StatelessWidget {
  const _NotificationsBellButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final repo = ServiceLocator.isRegistered<NotificationsRepository>()
        ? ServiceLocator.get<NotificationsRepository>()
        : null;

    if (repo == null) {
      return IconButton(
        tooltip: 'Notifications',
        onPressed: onPressed,
        icon: Icon(
          Icons.notifications_none_rounded,
          color: c.textPrimary,
          size: 22,
        ),
      );
    }

    return StreamBuilder<List<AppNotification>>(
      stream: repo.watchMyNotifications(),
      initialData: repo.lastNotifications,
      builder: (context, snapshot) {
        final unread = (snapshot.data ?? const <AppNotification>[])
            .where((n) => !n.isRead)
            .length;
        return IconButton(
          tooltip: 'Notifications',
          onPressed: onPressed,
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                unread > 0
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_none_rounded,
                color: c.textPrimary,
                size: 22,
              ),
              if (unread > 0)
                Positioned(
                  right: -5,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.error,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      unread > 99 ? '99+' : '$unread',
                      style: AppStyles.caption10Bold(
                        context,
                        color: Colors.white,
                      ).copyWith(fontSize: 9),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
