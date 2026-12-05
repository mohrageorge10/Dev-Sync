import 'dart:ui';

import 'package:devsync/core/database/cache.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:flutter/material.dart';

// Sleek bottom-anchored spotlight coach-mark tour pointing directly at each nav tab.
class AppGuidedTour extends StatefulWidget {
  const AppGuidedTour({super.key, required this.onFocusTab});

  final ValueChanged<int> onFocusTab;

  static const String seenKey = 'seenAppGuidedTour';

  // Notifier triggered from Settings to replay the tour directly on MainScreen.
  static final ValueNotifier<int> replayTrigger = ValueNotifier<int>(0);

  static bool get hasSeen => CacheHelper.getData<bool>(key: seenKey) ?? false;

  static Future<void> markSeen() async {
    try {
      await CacheHelper.saveData(key: seenKey, value: true);
    } catch (_) {}
  }

  static Future<void> reset() async {
    try {
      await CacheHelper.saveData(key: seenKey, value: false);
    } catch (_) {}
  }

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<int> onFocusTab,
  }) async {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'App Guided Tour',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, _, _) => AppGuidedTour(onFocusTab: onFocusTab),
      transitionBuilder: (_, anim, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
        child: child,
      ),
    );
    await markSeen();
  }

  @override
  State<AppGuidedTour> createState() => _AppGuidedTourState();
}

class _TourStep {
  const _TourStep({
    required this.icon,
    required this.tag,
    required this.title,
    required this.description,
    required this.pointerAlignmentX,
    this.tabIndex,
  });

  final IconData icon;
  final String tag;
  final String title;
  final String description;
  final double pointerAlignmentX;
  final int? tabIndex;
}

class _AppGuidedTourState extends State<AppGuidedTour> {
  int _index = 0;

  static const _steps = <_TourStep>[
    _TourStep(
      icon: Icons.explore_rounded,
      tag: 'DISCOVER',
      title: 'Find Projects & Teammates',
      description:
          'Explore open builds matched to your track, check real % Match reasons, and apply with an AI pitch.',
      pointerAlignmentX: -0.78,
      tabIndex: 0,
    ),
    _TourStep(
      icon: Icons.folder_copy_rounded,
      tag: 'PROJECTS',
      title: 'Launch & Manage Builds',
      description:
          'Plan projects with AI, track invitations, and evaluate developers using AI Fit Analysis.',
      pointerAlignmentX: -0.39,
      tabIndex: 1,
    ),
    _TourStep(
      icon: Icons.forum_rounded,
      tag: 'CHAT HUB',
      title: 'Messages & Communities',
      description:
          'Tap the center button anytime for Direct Messages, Team Channels, and AI Unread Summaries.',
      pointerAlignmentX: 0.0,
    ),
    _TourStep(
      icon: Icons.groups_rounded,
      tag: 'TEAMS',
      title: 'Ship Sprints Together',
      description:
          'Manage your team workspace, Kanban tasks, AI Sprint Tasks, and Git workflow rules.',
      pointerAlignmentX: 0.39,
      tabIndex: 2,
    ),
    _TourStep(
      icon: Icons.person_rounded,
      tag: 'PROFILE',
      title: 'Portfolio, Themes & Plans',
      description:
          'Showcase verified GitHub/Behance/CV credentials, toggle themes, and manage Free or Pro plans.',
      pointerAlignmentX: 0.78,
      tabIndex: 3,
    ),
  ];

  void _goTo(int next) {
    setState(() => _index = next);
    final tab = _steps[next].tabIndex;
    if (tab != null) widget.onFocusTab(tab);
  }

  void _finish() {
    widget.onFocusTab(0);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final step = _steps[_index];
    final isLast = _index == _steps.length - 1;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Stack(
      children: [
        // Dimmed backdrop that leaves the bottom nav bar visible for visual context.
        Positioned.fill(
          bottom: 94 + bottomInset,
          child: GestureDetector(
            onTap: () {},
            child: Container(
              color: Colors.black.withValues(alpha: isDark ? 0.56 : 0.36),
            ),
          ),
        ),
        // Bottom-anchored coach-mark card with animated pointer arrow.
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 98 + bottomInset),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Material(
                color: Colors.transparent,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                          decoration: BoxDecoration(
                            color: c.backgroundPrimary.withValues(
                              alpha: isDark ? 0.94 : 0.96,
                            ),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: c.primary.withValues(alpha: 0.32),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: isDark ? 0.42 : 0.14,
                                ),
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: c.subtleBlueSurface,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          step.icon,
                                          size: 14,
                                          color: c.primary,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          '${_index + 1}/${_steps.length} • ${step.tag}',
                                          style: AppStyles.caption10Bold(
                                            context,
                                            color: c.primary,
                                            letterSpacing: 0.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Spacer(),
                                  GestureDetector(
                                    onTap: _finish,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 2,
                                      ),
                                      child: Text(
                                        'Skip',
                                        style: AppStyles.body12Secondary(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 180),
                                child: Column(
                                  key: ValueKey(_index),
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      step.title,
                                      style: AppStyles.title16Bold(context),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      step.description,
                                      style: AppStyles.body12Secondary(
                                        context,
                                      ).copyWith(height: 1.45),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Row(
                                    children: [
                                      for (var i = 0; i < _steps.length; i++)
                                        AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 200,
                                          ),
                                          margin: const EdgeInsets.only(
                                            right: 5,
                                          ),
                                          width: i == _index ? 18 : 6,
                                          height: 6,
                                          decoration: BoxDecoration(
                                            color: i == _index
                                                ? c.primary
                                                : c.border,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const Spacer(),
                                  if (_index > 0) ...[
                                    SizedBox(
                                      height: 38,
                                      child: OutlinedButton(
                                        onPressed: () => _goTo(_index - 1),
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                          ),
                                          side: BorderSide(color: c.border),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              11,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          'Back',
                                          style: AppStyles.body12Bold(context),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  SizedBox(
                                    height: 38,
                                    child: FilledButton.icon(
                                      onPressed: isLast
                                          ? _finish
                                          : () => _goTo(_index + 1),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: c.primary,
                                        foregroundColor: c.onPrimary,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            11,
                                          ),
                                        ),
                                      ),
                                      iconAlignment: IconAlignment.end,
                                      icon: Icon(
                                        isLast
                                            ? Icons.check_rounded
                                            : Icons.arrow_forward_rounded,
                                        size: 16,
                                      ),
                                      label: Text(
                                        isLast ? 'Done' : 'Next',
                                        style: AppStyles.body12Bold(
                                          context,
                                          color: c.onPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Animated pointer arrow sliding smoothly to the active bottom nav icon.
                    SizedBox(
                      height: 11,
                      width: double.infinity,
                      child: AnimatedAlign(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment(step.pointerAlignmentX, 0),
                        child: CustomPaint(
                          size: const Size(20, 11),
                          painter: _DownArrowPainter(
                            color: c.backgroundPrimary.withValues(
                              alpha: isDark ? 0.94 : 0.96,
                            ),
                            borderColor: c.primary.withValues(alpha: 0.32),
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
      ],
    );
  }
}

class _DownArrowPainter extends CustomPainter {
  const _DownArrowPainter({required this.color, required this.borderColor});

  final Color color;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);

    final stroke = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0);
    canvas.drawPath(
      stroke,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _DownArrowPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.borderColor != borderColor;
}
