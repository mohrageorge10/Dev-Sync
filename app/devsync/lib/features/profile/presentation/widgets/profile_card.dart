import 'package:devsync/core/shared/glass/app_glass.dart';
import 'package:flutter/material.dart';

// Frosted-glass rounded container card for profile sections.
class ProfileCard extends StatelessWidget {
  const ProfileCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      borderRadius: 16,
      padding: padding,
      tintColor: color,
      borderColor: borderColor,
      child: SizedBox(width: double.infinity, child: child),
    );
  }
}
