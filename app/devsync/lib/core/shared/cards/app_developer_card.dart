import 'package:devsync/core/shared/glass/app_glass.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/subscription/presentation/widgets/pro_badge.dart';
import 'package:flutter/material.dart';

// Compact developer profile card.
class DeveloperProfileCard extends StatelessWidget {
  const DeveloperProfileCard({
    super.key,
    required this.name,
    required this.username,
    required this.title,
    required this.skills,
    required this.avatarUrl,
    this.githubConnected = false,
    this.isPro = false,
    this.matchPercent,
    this.matchReason,
    this.onMatchTap,
  });

  final String name, username, title, avatarUrl;
  final List<String> skills;
  final bool githubConnected;
  final bool isPro;
  final int? matchPercent;
  final String? matchReason;
  final VoidCallback? onMatchTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasAvatar = avatarUrl.trim().isNotEmpty;
    final avatarColor = AppColors.avatarColorFor(name);
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';

    return GlassContainer(
      borderRadius: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor:
                    hasAvatar ? c.subtleBlueSurface : c.subtle(avatarColor),
                backgroundImage: hasAvatar ? NetworkImage(avatarUrl) : null,
                child: hasAvatar
                    ? null
                    : Text(
                        initial,
                        style: AppStyles.avatarInitials(22, avatarColor),
                      ),
              ),
              const SizedBox(width: 10),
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
                            style: AppStyles.title15Bold(context),
                          ),
                        ),
                        if (isPro) ...[
                          const SizedBox(width: 6),
                          const ProBadge(),
                        ],
                      ],
                    ),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyles.body12Medium(context, color: c.primary),
                    ),
                  ],
                ),
              ),
              if (matchPercent != null)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onMatchTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: c.subtleBlueSurface,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$matchPercent% Match',
                          style: AppStyles.body11Bold(context, color: c.primary),
                        ),
                        if (onMatchTap != null) ...[
                          const SizedBox(width: 4),
                          Icon(
                            Icons.info_outline_rounded,
                            size: 13,
                            color: c.primary,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final s in skills.take(3))
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: c.border),
                  ),
                  child: Text(s, style: AppStyles.body11Medium(context)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
