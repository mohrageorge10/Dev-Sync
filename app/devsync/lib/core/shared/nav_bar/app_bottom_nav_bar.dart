import 'dart:ui';

import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/shared/glass/app_glass.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/chat/data/models/chat_message.dart';
import 'package:devsync/features/chat/data/repositories/chat_repository.dart';
import 'package:flutter/material.dart';

// Liquid Glass floating bottom navigation bar with auto-hide on scroll and frosted glass speed-dial.
class AppBottomNavBar extends StatelessWidget {
  const AppBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.onOpenChats,
    required this.onOpenCommunity,
    required this.isHubExpanded,
    required this.onToggleHub,
    this.visible = true,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onOpenChats;
  final VoidCallback onOpenCommunity;
  final bool isHubExpanded;
  final VoidCallback onToggleHub;
  final bool visible;

  static const _leftItems = [
    (
      index: 0,
      icon: Icons.explore_outlined,
      activeIcon: Icons.explore_rounded,
      label: 'Discover',
    ),
    (
      index: 1,
      icon: Icons.folder_copy_outlined,
      activeIcon: Icons.folder_copy_rounded,
      label: 'Projects',
    ),
  ];

  static const _rightItems = [
    (
      index: 2,
      icon: Icons.groups_2_outlined,
      activeIcon: Icons.groups_2_rounded,
      label: 'Teams',
    ),
    (
      index: 3,
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final showBar = visible || isHubExpanded;

    final chatRepo = ServiceLocator.isRegistered<ChatRepository>()
        ? ServiceLocator.get<ChatRepository>()
        : null;
    final unreadStream = chatRepo?.watchMyDirectChats() ??
        const Stream<List<DirectChatThread>>.empty();

    return StreamBuilder<List<DirectChatThread>>(
      stream: unreadStream,
      initialData: chatRepo?.lastDirectChats,
      builder: (context, snapshot) {
        final unreadDms = (snapshot.data ?? const <DirectChatThread>[])
            .fold<int>(0, (sum, t) => sum + t.unreadCount);

        return AnimatedSlide(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          offset: showBar ? Offset.zero : const Offset(0, 1.35),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: showBar ? 1.0 : 0.0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Floating frosted-glass speed-dial pills above the center orb.
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      switchInCurve: Curves.easeOutBack,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 0.72, end: 1.0).animate(
                            anim,
                          ),
                          alignment: Alignment.bottomCenter,
                          child: child,
                        ),
                      ),
                      child: isHubExpanded
                          ? Padding(
                              key: const ValueKey('glass_speed_dial'),
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _GlassActionPill(
                                    icon: Icons.hub_rounded,
                                    label: 'Communities',
                                    accent: c.primary,
                                    onTap: () {
                                      onToggleHub();
                                      onOpenCommunity();
                                    },
                                  ),
                                  const SizedBox(height: 8),
                                  _GlassActionPill(
                                    icon: Icons.chat_bubble_rounded,
                                    label: 'Chats',
                                    accent: c.primary,
                                    badgeCount: unreadDms,
                                    onTap: () {
                                      onToggleHub();
                                      onOpenChats();
                                    },
                                  ),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(key: ValueKey('hub_closed')),
                    ),

                    // Liquid Glass floating bottom bar.
                    GlassContainer(
                      borderRadius: 30,
                      blur: 24,
                      useBlur: true,
                      opacity: isDark ? 0.56 : 0.62,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: SizedBox(
                        height: 58,
                        child: Row(
                          children: [
                            for (final item in _leftItems)
                              Expanded(
                                child: _NavTabItem(
                                  icon: item.icon,
                                  activeIcon: item.activeIcon,
                                  label: item.label,
                                  selected: currentIndex == item.index,
                                  onTap: () {
                                    if (isHubExpanded) onToggleHub();
                                    onTap(item.index);
                                  },
                                ),
                              ),

                            // Center frosted-glass Hub orb.
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              child: GestureDetector(
                                onTap: onToggleHub,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    ClipOval(
                                      child: BackdropFilter(
                                        filter: ImageFilter.blur(
                                          sigmaX: 14,
                                          sigmaY: 14,
                                        ),
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 220,
                                          ),
                                          curve: Curves.easeOutCubic,
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: isHubExpanded
                                                  ? [
                                                      c.primary.withValues(
                                                        alpha: 0.22,
                                                      ),
                                                      c.primary.withValues(
                                                        alpha: 0.10,
                                                      ),
                                                    ]
                                                  : [
                                                      c.primary.withValues(
                                                        alpha: 0.92,
                                                      ),
                                                      const Color(0xFF1D4ED8)
                                                          .withValues(
                                                            alpha: 0.85,
                                                          ),
                                                    ],
                                            ),
                                            border: Border.all(
                                              color: isHubExpanded
                                                  ? c.primary.withValues(
                                                      alpha: 0.45,
                                                    )
                                                  : Colors.white.withValues(
                                                      alpha: 0.55,
                                                    ),
                                              width: 1.2,
                                            ),
                                          ),
                                          child: AnimatedRotation(
                                            duration: const Duration(
                                              milliseconds: 220,
                                            ),
                                            turns: isHubExpanded ? 0.125 : 0.0,
                                            child: Icon(
                                              isHubExpanded
                                                  ? Icons.add_rounded
                                                  : Icons.forum_rounded,
                                              color: isHubExpanded
                                                  ? c.primary
                                                  : Colors.white,
                                              size: 21,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (unreadDms > 0 && !isHubExpanded)
                                      Positioned(
                                        right: -2,
                                        top: -2,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                          ),
                                          constraints: const BoxConstraints(
                                            minWidth: 16,
                                            minHeight: 16,
                                          ),
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: c.error,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            border: Border.all(
                                              color: c.backgroundPrimary,
                                              width: 1.5,
                                            ),
                                          ),
                                          child: Text(
                                            unreadDms > 99
                                                ? '99+'
                                                : '$unreadDms',
                                            style: AppStyles.caption10Bold(
                                              context,
                                              color: Colors.white,
                                            ).copyWith(fontSize: 9),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),

                            for (final item in _rightItems)
                              Expanded(
                                child: _NavTabItem(
                                  icon: item.icon,
                                  activeIcon: item.activeIcon,
                                  label: item.label,
                                  selected: currentIndex == item.index,
                                  onTap: () {
                                    if (isHubExpanded) onToggleHub();
                                    onTap(item.index);
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            selected ? activeIcon : icon,
            size: 21,
            color: selected ? c.primary : c.textSecondary,
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: selected
                ? AppStyles.caption10Bold(context, color: c.primary)
                : AppStyles.caption10Secondary(context),
          ),
          const SizedBox(height: 2),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: selected ? 14 : 0,
            height: 2.5,
            decoration: BoxDecoration(
              color: c.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}

// Translucent frosted-glass pill action floating cleanly above the center Hub button.
class _GlassActionPill extends StatelessWidget {
  const _GlassActionPill({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GlassContainer(
      borderRadius: 24,
      blur: 24,
      useBlur: true,
      opacity: isDark ? 0.68 : 0.78,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: SizedBox(
            width: 170,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
              child: Row(
                children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: isDark ? 0.24 : 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: accent, size: 17),
                    ),
                    if (badgeCount > 0)
                      Positioned(
                        right: -3,
                        top: -3,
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
                            badgeCount > 99 ? '99+' : '$badgeCount',
                            style: AppStyles.caption10Bold(
                              context,
                              color: Colors.white,
                            ).copyWith(fontSize: 9),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 8),
                Text(label, style: AppStyles.body13Bold(context)),
              ],
            ),
          ),
          ),
        ),
      ),
    );
  }
}
