import 'package:devsync/core/animations/app_animations.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

// Theme-aware shimmer animation wrapper (no external package required).
class AppShimmer extends StatefulWidget {
  const AppShimmer({super.key, required this.child});

  final Widget child;

  @override
  State<AppShimmer> createState() => _AppShimmerState();
}

class _AppShimmerState extends State<AppShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppAnimations.shimmer,
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark ? c.surface : c.border.withValues(alpha: 0.45);
    final highlight = isDark
        ? c.border.withValues(alpha: 0.6)
        : c.backgroundPrimary.withValues(alpha: 0.9);

    return AnimatedBuilder(
      animation: _controller,
      builder: (_, child) {
        final slide = _controller.value * 2 - 1;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(-1.0 + slide * 2, -0.3),
            end: Alignment(1.0 + slide * 2, 0.3),
            colors: [base, highlight, base],
            stops: const [0.1, 0.5, 0.9],
          ).createShader(bounds),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

// Basic shimmer placeholder box.
class AppShimmerBox extends StatelessWidget {
  const AppShimmerBox({
    super.key,
    required this.width,
    required this.height,
    this.radius = 8,
    this.isCircle = false,
  });

  final double width;
  final double height;
  final double radius;
  final bool isCircle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: c.surface,
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircle ? null : BorderRadius.circular(radius),
      ),
    );
  }
}

// Shimmer skeleton matching a project card.
class ProjectCardShimmer extends StatelessWidget {
  const ProjectCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppShimmer(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.backgroundPrimary,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: c.border),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppShimmerBox(width: 44, height: 44, radius: 12),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppShimmerBox(width: 90, height: 18, radius: 99),
                      SizedBox(height: 8),
                      AppShimmerBox(width: 180, height: 16),
                    ],
                  ),
                ),
                AppShimmerBox(width: 56, height: 28, radius: 99),
              ],
            ),
            SizedBox(height: 12),
            AppShimmerBox(width: double.infinity, height: 12),
            SizedBox(height: 6),
            AppShimmerBox(width: 220, height: 12),
            SizedBox(height: 12),
            AppShimmerBox(width: double.infinity, height: 34, radius: 10),
            SizedBox(height: 12),
            Row(
              children: [
                AppShimmerBox(width: 68, height: 28, radius: 99),
                SizedBox(width: 8),
                AppShimmerBox(width: 58, height: 28, radius: 99),
                SizedBox(width: 8),
                AppShimmerBox(width: 74, height: 28, radius: 99),
              ],
            ),
            SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppShimmerBox(width: 110, height: 14),
                AppShimmerBox(width: 92, height: 36, radius: 10),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Shimmer skeleton matching a developer card.
class DeveloperCardShimmer extends StatelessWidget {
  const DeveloperCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppShimmer(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.backgroundPrimary,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: c.border),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppShimmerBox(width: 52, height: 52, isCircle: true),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppShimmerBox(width: 140, height: 16),
                      SizedBox(height: 8),
                      AppShimmerBox(width: 110, height: 12),
                    ],
                  ),
                ),
                AppShimmerBox(width: 36, height: 36, radius: 10),
              ],
            ),
            SizedBox(height: 12),
            Row(
              children: [
                AppShimmerBox(width: 64, height: 28, radius: 99),
                SizedBox(width: 8),
                AppShimmerBox(width: 56, height: 28, radius: 99),
                SizedBox(width: 8),
                AppShimmerBox(width: 72, height: 28, radius: 99),
              ],
            ),
            SizedBox(height: 12),
            AppShimmerBox(width: double.infinity, height: 42, radius: 12),
            SizedBox(height: 14),
            AppShimmerBox(width: double.infinity, height: 44, radius: 12),
          ],
        ),
      ),
    );
  }
}

// Shimmer skeleton matching a list of chat threads in MessagesInboxScreen.
class ChatListShimmer extends StatelessWidget {
  const ChatListShimmer({super.key, this.itemCount = 6});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const nameWidths = [130.0, 160.0, 115.0, 145.0, 125.0, 150.0];
    const previewWidths = [210.0, 175.0, 230.0, 160.0, 195.0, 180.0];

    return AppShimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, index) {
          final nameW = nameWidths[index % nameWidths.length];
          final previewW = previewWidths[index % previewWidths.length];
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.backgroundPrimary,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.border),
            ),
            child: Row(
              children: [
                const AppShimmerBox(width: 44, height: 44, isCircle: true),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          AppShimmerBox(width: nameW, height: 14, radius: 6),
                          const AppShimmerBox(width: 28, height: 11, radius: 5),
                        ],
                      ),
                      const SizedBox(height: 8),
                      AppShimmerBox(width: previewW, height: 12, radius: 6),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// Shimmer skeleton matching alternating chat bubbles inside a chat room.
class ChatMessagesShimmer extends StatelessWidget {
  const ChatMessagesShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const items = [
      (isMe: false, width: 210.0, height: 54.0),
      (isMe: true, width: 175.0, height: 46.0),
      (isMe: false, width: 240.0, height: 68.0),
      (isMe: true, width: 195.0, height: 52.0),
      (isMe: false, width: 155.0, height: 44.0),
      (isMe: true, width: 225.0, height: 60.0),
    ];

    return AppShimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 18, 14, 18),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, i) {
          final item = items[i];
          return Align(
            alignment: item.isMe ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: item.width,
              height: item.height,
              decoration: BoxDecoration(
                color: c.backgroundPrimary,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(item.isMe ? 16 : 4),
                  bottomRight: Radius.circular(item.isMe ? 4 : 16),
                ),
                border: Border.all(color: c.border),
              ),
            ),
          );
        },
      ),
    );
  }
}

// Shimmer skeleton list for project/team/match screens.
class ProjectListShimmer extends StatelessWidget {
  const ProjectListShimmer({super.key, this.itemCount = 3});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: itemCount,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, _) => const ProjectCardShimmer(),
    );
  }
}
