import 'dart:math' as math;

import 'package:devsync/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

// Subtle WhatsApp-inspired developer doodle wallpaper adapting to light and dark themes.
class ChatWallpaperBackground extends StatelessWidget {
  const ChatWallpaperBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseStart = isDark
        ? c.surface
        : Color.lerp(c.surface, c.subtleBlueSurface, 0.55)!;
    final baseEnd = isDark
        ? Color.lerp(c.surface, c.backgroundPrimary, 0.3)!
        : c.surface;
    final patternColor = c.primary.withValues(alpha: isDark ? 0.08 : 0.065);
    final glowColor = c.primary.withValues(alpha: isDark ? 0.11 : 0.08);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [baseStart, baseEnd],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Soft ambient corner glows for a layered premium depth.
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.95, -0.85),
                  radius: 1.05,
                  colors: [glowColor, Colors.transparent],
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.9, 0.9),
                  radius: 0.95,
                  colors: [
                    c.primary.withValues(alpha: isDark ? 0.07 : 0.05),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          RepaintBoundary(
            child: CustomPaint(
              painter: _DevDoodleWallpaperPainter(color: patternColor),
              size: Size.infinite,
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _DevDoodleWallpaperPainter extends CustomPainter {
  const _DevDoodleWallpaperPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    const tile = 84.0;
    final cols = (size.width / tile).ceil() + 1;
    final rows = (size.height / tile).ceil() + 1;

    for (var r = 0; r < rows; r++) {
      for (var col = 0; col < cols; col++) {
        final offsetX = col * tile + (r.isOdd ? tile * 0.5 : 0);
        final offsetY = r * tile;
        final kind = (r * 3 + col) % 4;

        canvas.save();
        canvas.translate(offsetX, offsetY);
        canvas.rotate(((r + col) % 3 - 1) * 0.18);

        switch (kind) {
          case 0:
            // Code brackets </>
            _drawCodeBrackets(canvas, stroke);
          case 1:
            // Git branch node icon
            _drawGitBranch(canvas, stroke, fill);
          case 2:
            // Terminal >_
            _drawTerminal(canvas, stroke);
          case 3:
            // Chat bubble outline
            _drawMiniBubble(canvas, stroke);
        }

        // Subtle geometric dot accent
        canvas.drawCircle(const Offset(34, 26), 1.6, fill);
        canvas.restore();
      }
    }
  }

  void _drawCodeBrackets(Canvas canvas, Paint p) {
    final left = Path()
      ..moveTo(-8, -5)
      ..lineTo(-13, 0)
      ..lineTo(-8, 5);
    final right = Path()
      ..moveTo(8, -5)
      ..lineTo(13, 0)
      ..lineTo(8, 5);
    canvas.drawPath(left, p);
    canvas.drawPath(right, p);
    canvas.drawLine(const Offset(2.5, -7), const Offset(-2.5, 7), p);
  }

  void _drawGitBranch(Canvas canvas, Paint stroke, Paint fill) {
    canvas.drawCircle(const Offset(-5, -7), 2.3, stroke);
    canvas.drawCircle(const Offset(-5, 7), 2.3, stroke);
    canvas.drawCircle(const Offset(6, -2), 2.3, fill);
    canvas.drawLine(const Offset(-5, -4.5), const Offset(-5, 4.5), stroke);
    final curve = Path()
      ..moveTo(-5, 4)
      ..quadraticBezierTo(-4, -2, 4, -2);
    canvas.drawPath(curve, stroke);
  }

  void _drawTerminal(Canvas canvas, Paint p) {
    final rect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-11, -8, 22, 16),
      const Radius.circular(4),
    );
    canvas.drawRRect(rect, p);
    final chevron = Path()
      ..moveTo(-6, -3)
      ..lineTo(-2.5, 0)
      ..lineTo(-6, 3);
    canvas.drawPath(chevron, p);
    canvas.drawLine(const Offset(0, 3), const Offset(5.5, 3), p);
  }

  void _drawMiniBubble(Canvas canvas, Paint p) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-10, -7, 20, 13),
          const Radius.circular(5),
        ),
      );
    canvas.drawPath(path, p);
    canvas.drawArc(
      const Rect.fromLTWH(-4, -3, 8, 5),
      0,
      math.pi,
      false,
      p,
    );
  }

  @override
  bool shouldRepaint(covariant _DevDoodleWallpaperPainter oldDelegate) =>
      oldDelegate.color != color;
}
