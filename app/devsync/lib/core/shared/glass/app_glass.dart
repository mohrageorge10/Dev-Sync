import 'dart:ui';

import 'package:devsync/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

// Luminous ambient mesh backdrop that makes frosted-glass cards, bars, and sheets visibly refract light.
class GlassScaffoldBackground extends StatelessWidget {
  const GlassScaffoldBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseTop = isDark ? const Color(0xFF070D1B) : const Color(0xFFEAF1FF);
    final baseMid = isDark ? const Color(0xFF0B1325) : const Color(0xFFF4F7FD);
    final baseBot = isDark ? const Color(0xFF090F1E) : const Color(0xFFEEF2FF);

    return Stack(
      fit: StackFit.expand,
      children: [
        // Rasterize the static aurora mesh once on the GPU for 60fps scrolling.
        RepaintBoundary(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [baseTop, baseMid, baseBot],
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Top-right sapphire aurora orb.
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.88, -0.78),
                        radius: 0.92,
                        colors: [
                          const Color(0xFF3B82F6).withValues(
                            alpha: isDark ? 0.24 : 0.20,
                          ),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                // Mid-left violet aurora orb.
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(-0.92, -0.05),
                        radius: 0.85,
                        colors: [
                          const Color(0xFF818CF8).withValues(
                            alpha: isDark ? 0.18 : 0.16,
                          ),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                // Bottom-right cyan aurora orb (visible right behind the floating glass bottom nav).
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.75, 0.92),
                        radius: 0.90,
                        colors: [
                          const Color(0xFF06B6D4).withValues(
                            alpha: isDark ? 0.18 : 0.16,
                          ),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

// Reusable Liquid Glass container. Enable [useBlur] only on fixed chrome/overlays (not scrolling list items) to keep 60fps.
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.borderRadius = 20,
    this.blur = 20,
    this.useBlur = false,
    this.padding,
    this.tintColor,
    this.opacity,
    this.borderColor,
    this.showShadow = true,
  });

  final Widget child;
  final double borderRadius;
  final double blur;
  final bool useBlur;
  final EdgeInsetsGeometry? padding;
  final Color? tintColor;
  final double? opacity;
  final Color? borderColor;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseTint = tintColor ?? (isDark ? const Color(0xFF1E293B) : Colors.white);
    final topAlpha = opacity ?? (isDark ? 0.58 : 0.76);
    final botAlpha = (topAlpha - 0.14).clamp(0.16, 0.92);

    final inner = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            baseTint.withValues(alpha: topAlpha),
            baseTint.withValues(alpha: botAlpha),
          ],
        ),
        border: Border.all(
          color: borderColor ??
              (isDark
                  ? Colors.white.withValues(alpha: 0.14)
                  : Colors.white.withValues(alpha: 0.85)),
          width: 1.15,
        ),
      ),
      child: child,
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.28)
                      : c.primary.withValues(alpha: 0.07),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: useBlur
          ? ClipRRect(
              borderRadius: BorderRadius.circular(borderRadius),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                child: inner,
              ),
            )
          : inner,
    );
  }
}
