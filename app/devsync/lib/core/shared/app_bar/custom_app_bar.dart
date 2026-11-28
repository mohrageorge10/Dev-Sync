import 'dart:ui';

import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/core/theme/theme_controller.dart';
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AppBar(
      backgroundColor: c.backgroundPrimary.withValues(
        alpha: isDark ? 0.65 : 0.72,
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
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.white.withValues(alpha: 0.75),
        ),
      ),
      actions: [
        ...extraActions,
        if (showActions) ...[
          IconButton(
            tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
            onPressed: () => ThemeController.instance.toggle(),
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_outlined,
              color: isDark ? c.warning : c.textPrimary,
              size: 21,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              onPressed: onNotificationTap ?? () {},
              icon: Icon(
                Icons.notifications_none_rounded,
                color: c.textPrimary,
                size: 22,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
