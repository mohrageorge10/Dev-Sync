import 'dart:ui';

import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/routing/app_routes.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/core/theme/theme_controller.dart';
import 'package:devsync/features/profile/presentation/cubit/profile_controller.dart';
import 'package:devsync/features/settings/presentation/widgets/contact_support_sheet.dart';
import 'package:devsync/features/subscription/data/models/subscription_model.dart';
import 'package:devsync/features/subscription/presentation/cubit/subscription_cubit.dart';
import 'package:devsync/features/subscription/presentation/widgets/pro_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// Frosted-glass profile menu drawer with Plans card, grouped menu sections, and Sign Out.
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
      barrierColor: Colors.black.withValues(alpha: 0.34),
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

  void _openRoute(BuildContext context, String route) {
    final nav = Navigator.of(context, rootNavigator: true);
    Navigator.of(context).pop();
    nav.pushNamed(route);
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
    final hasSub = ServiceLocator.isRegistered<SubscriptionCubit>();

    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      width: 304,
      child: ClipRRect(
        borderRadius: const BorderRadius.horizontal(left: Radius.circular(28)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            decoration: BoxDecoration(
              color: c.backgroundPrimary.withValues(alpha: isDark ? 0.9 : 0.94),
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
                    // Profile header with Free/Pro badge.
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 12, 14),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 23,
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
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppStyles.body14Bold(context),
                                      ),
                                    ),
                                    if (hasSub)
                                      BlocBuilder<
                                        SubscriptionCubit,
                                        SubscriptionModel
                                      >(
                                        bloc: ServiceLocator.get<
                                          SubscriptionCubit
                                        >(),
                                        builder: (_, sub) => Padding(
                                          padding: const EdgeInsets.only(
                                            left: 6,
                                          ),
                                          child: PlanBadge(isPro: sub.isPro),
                                        ),
                                      ),
                                  ],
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
                            visualDensity: VisualDensity.compact,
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
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
                        children: [
                          if (hasSub)
                            BlocBuilder<SubscriptionCubit, SubscriptionModel>(
                              bloc: ServiceLocator.get<SubscriptionCubit>(),
                              builder: (ctx, sub) => _DrawerPlanCard(
                                sub: sub,
                                onTap: () =>
                                    _openRoute(ctx, AppRoutes.upgradePro),
                              ),
                            ),
                          const SizedBox(height: 16),
                          const _DrawerSectionLabel('WORKSPACE'),
                          _DrawerGroupCard(
                            children: [
                              _DrawerMenuRow(
                                icon: Icons.workspace_premium_outlined,
                                iconColor: c.primary,
                                iconBg: c.subtleBlueSurface,
                                title: 'Plans & Billing',
                                subtitle: 'Compare Free vs Pro features',
                                onTap: () =>
                                    _openRoute(context, AppRoutes.upgradePro),
                              ),
                              Divider(
                                height: 1,
                                indent: 56,
                                color: c.border.withValues(alpha: 0.7),
                              ),
                              _DrawerMenuRow(
                                icon: Icons.bookmark_outline_rounded,
                                iconColor: c.primary,
                                iconBg: c.subtleBlueSurface,
                                title: 'Saved',
                                subtitle: 'Bookmarked projects & developers',
                                onTap: () =>
                                    _openRoute(context, AppRoutes.saved),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const _DrawerSectionLabel('PREFERENCES'),
                          _DrawerGroupCard(
                            children: [
                              ValueListenableBuilder<ThemeMode>(
                                valueListenable: ThemeController.instance,
                                builder: (_, mode, _) {
                                  final dark = mode == ThemeMode.dark;
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    child: Row(
                                      children: [
                                        _DrawerIconBox(
                                          color: c.subtle(
                                            dark ? c.warning : c.primary,
                                          ),
                                          icon: dark
                                              ? Icons.light_mode_rounded
                                              : Icons.dark_mode_outlined,
                                          iconColor: dark
                                              ? c.warning
                                              : c.primary,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Dark Mode',
                                                style: AppStyles.body13Bold(
                                                  context,
                                                ),
                                              ),
                                              Text(
                                                dark
                                                    ? 'Glass Dark theme'
                                                    : 'Glass Light theme',
                                                style:
                                                    AppStyles.body11Secondary(
                                                      context,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Switch.adaptive(
                                          value: dark,
                                          onChanged: (_) =>
                                              ThemeController.instance.toggle(),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                              Divider(
                                height: 1,
                                indent: 56,
                                color: c.border.withValues(alpha: 0.7),
                              ),
                              _DrawerMenuRow(
                                icon: Icons.settings_outlined,
                                iconColor: c.textPrimary,
                                iconBg: c.backgroundPrimary,
                                title: 'Settings',
                                subtitle: 'Account, privacy & preferences',
                                onTap: () =>
                                    _openRoute(context, AppRoutes.settings),
                              ),
                              Divider(
                                height: 1,
                                indent: 56,
                                color: c.border.withValues(alpha: 0.7),
                              ),
                              _DrawerMenuRow(
                                icon: Icons.support_agent_rounded,
                                iconColor: c.primary,
                                iconBg: c.subtleBlueSurface,
                                title: 'Contact Support',
                                subtitle: 'Report an issue or send feedback',
                                onTap: () {
                                  final rootCtx = Navigator.of(
                                    context,
                                    rootNavigator: true,
                                  ).context;
                                  Navigator.of(context).pop();
                                  ContactSupportSheet.show(rootCtx);
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Pinned Sign Out footer.
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
                      child: InkWell(
                        onTap: () {
                          Navigator.of(context).pop();
                          onSignOut();
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: c.error.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: c.error.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.logout_rounded,
                                size: 18,
                                color: c.error,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Sign Out',
                                style: AppStyles.body13Bold(
                                  context,
                                  color: c.error,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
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

class _DrawerPlanCard extends StatelessWidget {
  const _DrawerPlanCard({required this.sub, required this.onTap});

  final SubscriptionModel sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final usedRatio = sub.isPro
        ? 1.0
        : (sub.remainingAiCredits / SubscriptionModel.freeAiDailyLimit).clamp(
            0.0,
            1.0,
          );

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: sub.isPro
                ? [c.primary, const Color(0xFF7C3AED)]
                : [
                    c.primary.withValues(alpha: 0.12),
                    const Color(0xFF7C3AED).withValues(alpha: 0.08),
                  ],
          ),
          border: Border.all(
            color: sub.isPro
                ? Colors.transparent
                : c.primary.withValues(alpha: 0.28),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.workspace_premium_rounded,
                  size: 18,
                  color: sub.isPro ? Colors.white : c.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    sub.isPro ? 'DevSync Pro' : 'Free Plan',
                    style: AppStyles.body14Bold(
                      context,
                      color: sub.isPro ? Colors.white : c.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: sub.isPro
                        ? Colors.white.withValues(alpha: 0.22)
                        : c.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    sub.isPro ? 'Manage' : 'Upgrade',
                    style: AppStyles.caption10Bold(
                      context,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              sub.isPro
                  ? 'Unlimited AI tools, projects & priority boost'
                  : '${sub.remainingAiCredits}/${SubscriptionModel.freeAiDailyLimit} free AI credits left today',
              style: AppStyles.body11Medium(
                context,
                color: sub.isPro
                    ? Colors.white.withValues(alpha: 0.9)
                    : c.textSecondary,
              ),
            ),
            if (!sub.isPro) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: usedRatio,
                  minHeight: 5,
                  backgroundColor: c.border.withValues(alpha: 0.6),
                  valueColor: AlwaysStoppedAnimation<Color>(c.primary),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DrawerSectionLabel extends StatelessWidget {
  const _DrawerSectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6, bottom: 6),
      child: Text(
        text,
        style: AppStyles.caption10Bold(
          context,
          color: context.colors.textSecondary,
        ).copyWith(letterSpacing: 0.8),
      ),
    );
  }
}

class _DrawerGroupCard extends StatelessWidget {
  const _DrawerGroupCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.border.withValues(alpha: 0.8)),
      ),
      child: Column(children: children),
    );
  }
}

class _DrawerMenuRow extends StatelessWidget {
  const _DrawerMenuRow({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            _DrawerIconBox(color: iconBg, icon: icon, iconColor: iconColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppStyles.body13Bold(context)),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyles.body11Secondary(context),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 18, color: c.textSecondary),
          ],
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
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 18, color: iconColor),
    );
  }
}
