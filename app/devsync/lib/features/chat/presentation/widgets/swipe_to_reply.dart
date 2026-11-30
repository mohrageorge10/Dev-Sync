import 'package:devsync/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Swipe-right-to-reply wrapper with elastic drag, reply badge, and haptic feedback.
class SwipeToReply extends StatefulWidget {
  const SwipeToReply({
    super.key,
    required this.enabled,
    required this.onReply,
    required this.child,
  });

  final bool enabled;
  final VoidCallback? onReply;
  final Widget child;

  @override
  State<SwipeToReply> createState() => _SwipeToReplyState();
}

class _SwipeToReplyState extends State<SwipeToReply>
    with SingleTickerProviderStateMixin {
  static const double _triggerOffset = 52;
  static const double _maxOffset = 72;

  late final AnimationController _snapCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );
  Animation<double>? _snapAnim;
  double _offset = 0;
  bool _triggered = false;

  @override
  void dispose() {
    _snapCtrl.dispose();
    super.dispose();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!widget.enabled) return;
    if (_snapCtrl.isAnimating) _snapCtrl.stop();

    final delta = details.delta.dx;
    final damped = delta > 0 && _offset > _triggerOffset ? delta * 0.35 : delta;
    final next = (_offset + damped).clamp(0.0, _maxOffset);

    if (!_triggered && next >= _triggerOffset) {
      _triggered = true;
      HapticFeedback.lightImpact();
    }
    if (next != _offset) {
      setState(() => _offset = next);
    }
  }

  void _onDragEnd() {
    final shouldReply = _triggered;
    _triggered = false;
    final start = _offset;
    if (start > 0) {
      _snapAnim = Tween<double>(begin: start, end: 0).animate(
        CurvedAnimation(parent: _snapCtrl, curve: Curves.easeOutCubic),
      )..addListener(() {
          if (mounted) setState(() => _offset = _snapAnim!.value);
        });
      _snapCtrl.forward(from: 0);
    }
    if (shouldReply) {
      widget.onReply?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;

    final c = context.colors;
    final progress = (_offset / _triggerOffset).clamp(0.0, 1.0);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: _onDragUpdate,
      onHorizontalDragEnd: (_) => _onDragEnd(),
      onHorizontalDragCancel: _onDragEnd,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          if (_offset > 2)
            Positioned(
              left: 4,
              child: Opacity(
                opacity: progress,
                child: Transform.scale(
                  scale: 0.65 + (0.35 * progress),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: progress >= 1.0
                          ? c.primary
                          : c.backgroundPrimary.withValues(alpha: 0.92),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: progress >= 1.0 ? c.primary : c.border,
                      ),
                    ),
                    child: Icon(
                      Icons.reply_rounded,
                      size: 16,
                      color: progress >= 1.0 ? c.onPrimary : c.primary,
                    ),
                  ),
                ),
              ),
            ),
          Transform.translate(
            offset: Offset(_offset, 0),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}
