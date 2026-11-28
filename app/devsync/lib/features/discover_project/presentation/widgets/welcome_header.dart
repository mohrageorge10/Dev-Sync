import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:flutter/material.dart';

// Greeting header on the home screen.
class WelcomeHeader extends StatelessWidget {
  const WelcomeHeader({
    super.key,
    required this.greeting,
    required this.userName,
    this.onAiTap,
  });

  final String greeting;
  final String userName;
  final VoidCallback? onAiTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$greeting, $userName 👋',
                style: AppStyles.h20(context),
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                "Here are today's top curated opportunities",
                style: AppStyles.body13Secondary(context),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                c.primary,
                Color.lerp(c.primary, const Color(0xFF1D4ED8), 0.45)!,
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: c.primary.withValues(alpha: 0.25),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onAiTap,
              borderRadius: BorderRadius.circular(22),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      color: c.onPrimary,
                      size: 15,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'AI Match',
                      style: AppStyles.body12Bold(context, color: c.onPrimary),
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