import 'dart:ui' as ui;

import 'package:devsync/core/database/cache.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

// App-wide theme mode controller with silky 60fps GPU-snapshot cross-fade transition.
class ThemeController extends ValueNotifier<ThemeMode> {
  ThemeController._() : super(ThemeMode.light);

  static final ThemeController instance = ThemeController._();

  static const _cacheKey = 'app_theme_mode';

  Future<void> Function(VoidCallback applyTheme)? _transitionRunner;

  bool get isDark => value == ThemeMode.dark;

  void attachTransitionRunner(
    Future<void> Function(VoidCallback applyTheme)? runner,
  ) {
    _transitionRunner = runner;
  }

  void load() {
    try {
      final saved = CacheHelper.getDataString(key: _cacheKey);
      if (saved == 'dark') {
        value = ThemeMode.dark;
      } else if (saved == 'light') {
        value = ThemeMode.light;
      }
    } catch (_) {}
  }

  Future<void> setMode(ThemeMode mode) async {
    if (value == mode) return;
    void apply() {
      value = mode;
    }

    if (_transitionRunner != null) {
      await _transitionRunner!(apply);
    } else {
      apply();
    }

    try {
      await CacheHelper.saveData(
        key: _cacheKey,
        value: mode == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (_) {}
  }

  Future<void> toggle() => setMode(isDark ? ThemeMode.light : ThemeMode.dark);
}

// Wraps the app root to perform a zero-jank GPU-snapshot cross-fade on Light/Dark switches.
class ThemeTransitionHost extends StatefulWidget {
  const ThemeTransitionHost({super.key, required this.child});

  final Widget child;

  @override
  State<ThemeTransitionHost> createState() => _ThemeTransitionHostState();
}

class _ThemeTransitionHostState extends State<ThemeTransitionHost>
    with SingleTickerProviderStateMixin {
  final GlobalKey _boundaryKey = GlobalKey();
  late final AnimationController _animCtrl;
  ui.Image? _snapshot;
  bool _animating = false;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() {
            _snapshot?.dispose();
            _snapshot = null;
            _animating = false;
          });
        }
      });
    ThemeController.instance.attachTransitionRunner(_runSmoothTransition);
  }

  @override
  void dispose() {
    ThemeController.instance.attachTransitionRunner(null);
    _snapshot?.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _runSmoothTransition(VoidCallback applyTheme) async {
    if (!mounted || _animating) {
      applyTheme();
      return;
    }
    try {
      final boundary =
          _boundaryKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) {
        applyTheme();
        return;
      }
      final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
      final img = await boundary.toImage(pixelRatio: dpr.clamp(1.0, 2.0));
      if (!mounted) {
        img.dispose();
        return;
      }
      _snapshot?.dispose();
      setState(() {
        _snapshot = img;
        _animating = true;
      });
      applyTheme();
      _animCtrl.forward(from: 0);
    } catch (_) {
      applyTheme();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        RepaintBoundary(key: _boundaryKey, child: widget.child),
        if (_snapshot != null)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _animCtrl,
                builder: (_, _) {
                  final t = Curves.easeInOutSine.transform(_animCtrl.value);
                  return Opacity(
                    opacity: (1.0 - t).clamp(0.0, 1.0),
                    child: RawImage(
                      image: _snapshot,
                      fit: BoxFit.fill,
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}
