import 'dart:ui';

import 'package:devsync/core/routing/app_routes.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/core/theme/theme_controller.dart';
import 'package:devsync/features/profile/presentation/cubit/profile_controller.dart';
import 'package:flutter/material.dart';

// Frosted-glass profile menu drawer (Saved, Theme toggle, Settings, Sign Out).
class ProfileMenuDrawer extends StatelessWidget {
  const ProfileMenuDrawer({
    super.key,
    required this.profile,
    required this.onSignOut,
  });

  final ProfileController profile;
  final VoidCallback onSignOut;

  // Present the drawer above the root shell (including floating bottom nav).
  static Future<void> show(
    BuildContext context, {
    required ProfileController profile,
    required VoidCallback onSignOut,
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Profile Menu',
      barrierColor: Colors.black.withValues(alpha: 0.32),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (ctx, _, _) => Align(
        alignment: Alignment.centerRight,
        child: ProfileMenuDrawer(profile: profile, onSignOut: onSignOut),
      ),
      transitionBuilder: (_, anim, _, child) {
        final offset = Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic));
        return SlideTransition(position: offset, child: child);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final name = profile.displayName.trim().isNotEmpty
        ? profile.displayName.trim()
        : 'Developer';
    final initial = name[0].toUpperCase();
    final photo = profile.photoUrl?.trim() ?? '';

    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      width: 290,
      child: ClipRRect(
        borderRadius: const BorderRadius.horizontal(left: Radius.circular(26)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            decoration: BoxDecoration(
              color: c.backgroundPrimary.withValues(alpha: isDark ? 0.86 : 0.92),
              border: Border(
                left: BorderSide(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.12)
                      : c.border,
                ),
              ),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 18, 12, 14),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: c.subtleBlueSurface,
                          backgroundImage:
                              photo.isNotEmpty ? NetworkImage(photo) : null,
                          child: photo.isEmpty
                              ? Text(
                                  initial,
                                  style: AppStyles.title15Bold(
                                    context,
                                    color: c.primary,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppStyles.body14Bold(context),
                              ),
                              if (profile.username.trim().isNotEmpty)
                                Text(
                                  '@${profile.username.replaceAll('@', '')}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppStyles.body11Secondary(context),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            size: 20,
                            color: c.textSecondary,
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: c.border),
                  const SizedBox(height: 8),
                  ListTile(
                    leading: _DrawerIconBox(
                      color: c.subtleBlueSurface,
                      icon: Icons.bookmark_outline_rounded,
                      iconColor: c.primary,
                    ),
                    title: Text('Saved', style: AppStyles.body14Bold(context)),
                    subtitle: Text(
                      'Bookmarked projects & developers',
                      style: AppStyles.body11Secondary(context),
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).pushNamed(AppRoutes.saved);
                    },
                  ),
                  ValueListenableBuilder<ThemeMode>(
                    valueListenable: ThemeController.instance,
                    builder: (_, mode, _) {
                      final dark = mode == ThemeMode.dark;
                      return SwitchListTile.adaptive(
                        secondary: _DrawerIconBox(
                          color: c.subtle(dark ? c.warning : c.primary),
                          icon: dark
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_outlined,
                          iconColor: dark ? c.warning : c.primary,
                        ),
                        title: Text(
                          'Dark Mode',
                          style: AppStyles.body14Bold(context),
                        ),
                        subtitle: Text(
                          dark ? 'Glass Dark theme' : 'Glass Light theme',
                          style: AppStyles.body11Secondary(context),
                        ),
                        value: dark,
                        onChanged: (_) => ThemeController.instance.toggle(),
                      );
                    },
                  ),
                  ListTile(
                    leading: _DrawerIconBox(
                      color: c.surface,
                      icon: Icons.settings_outlined,
                      iconColor: c.textPrimary,
                    ),
                    title: Text(
                      'Settings',
                      style: AppStyles.body14Bold(context),
                    ),
                    subtitle: Text(
                      'Account, privacy & preferences',
                      style: AppStyles.body11Secondary(context),
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).pushNamed(AppRoutes.settings);
                    },
                  ),
                  const Spacer(),
                  Divider(height: 1, color: c.border),
                  ListTile(
                    leading: _DrawerIconBox(
                      color: c.subtle(c.error),
                      icon: Icons.logout_rounded,
                      iconColor: c.error,
                    ),
                    title: Text(
                      'Sign Out',
                      style: AppStyles.body14Bold(context, color: c.error),
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      onSignOut();
                    },
                  ),
                  const SizedBox(height: 12),
                ],
              ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DrawerIconBox extends StatelessWidget {
  const _DrawerIconBox({
    required this.color,
    required this.icon,
    required this.iconColor,
  });

  final Color color;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 20, color: iconColor),
    );
  }
}
