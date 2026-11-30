import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:flutter/material.dart';
import '../../../data/models/developer_model.dart';
import '../section_card.dart';
import '../skill_chip.dart';
import '../status_chip.dart';
import '../user_avatar.dart';

// Developer summary card displayed on the Invite Developer screen.
class DeveloperCard extends StatelessWidget {
  const DeveloperCard({
    super.key,
    required this.developer,
    this.photoUrl = '',
    this.subtitle,
    this.aiFitScore,
  });

  final DeveloperModel developer;
  final String photoUrl;
  final String? subtitle;
  final int? aiFitScore;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final score = aiFitScore ?? developer.fitPercent;
    final badgeColor = score >= 80
        ? c.success
        : score >= 60
        ? c.primary
        : c.warning;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (photoUrl.isNotEmpty)
                CircleAvatar(
                  radius: 26,
                  backgroundColor: c.subtleBlueSurface,
                  backgroundImage: NetworkImage(photoUrl),
                )
              else
                UserAvatar(name: developer.name, radius: 26),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(developer.name, style: AppStyles.title16Bold(context)),
                    const SizedBox(height: 2),
                    Text(
                      (subtitle != null && subtitle!.isNotEmpty)
                          ? subtitle!
                          : developer.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyles.body12Secondary(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusChip(
                label: aiFitScore != null ? '$score% AI Fit' : '$score% Fit',
                color: badgeColor,
                background: c.subtle(badgeColor),
              ),
            ],
          ),
          if (developer.skills.isNotEmpty) ...[
            const SizedBox(height: 12),
            SkillWrap(developer.skills),
          ],
        ],
      ),
    );
  }
}
