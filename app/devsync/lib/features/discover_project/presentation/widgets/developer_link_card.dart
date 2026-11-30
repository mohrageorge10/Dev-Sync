import 'package:devsync/core/routing/app_routes.dart';
import 'package:devsync/core/shared/buttons/app_secondary_button.dart';
import 'package:devsync/core/shared/cards/app_developer_card.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/discover_project/data/model/developer_model.dart';
import 'package:flutter/material.dart';

// Clickable developer card that opens the public profile or match breakdown sheet.
class DeveloperLinkCard extends StatelessWidget {
  const DeveloperLinkCard({
    super.key,
    required this.developer,
    this.isGuest = false,
    this.onConnect,
  });

  final DeveloperModel developer;
  final bool isGuest;
  final VoidCallback? onConnect;

  void _openProfile(BuildContext context) {
    Navigator.of(context).pushNamed(
      AppRoutes.publicProfile,
      arguments: (developer: developer, isGuest: isGuest),
    );
  }

  void _showMatchReasons(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.backgroundPrimary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _DeveloperMatchReasonsSheet(
        developer: developer,
        onViewProfile: () {
          Navigator.pop(context);
          _openProfile(context);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openProfile(context),
          child: DeveloperProfileCard(
            name: developer.name,
            username: developer.username,
            title: developer.subtitle,
            skills: developer.skills,
            avatarUrl: developer.imageUrl ?? '',
            githubConnected: developer.hasGithub,
            isPro: developer.isPro,
            matchPercent: developer.matchPercent,
            matchReason: developer.bio,
            onMatchTap: () => _showMatchReasons(context),
          ),
        ),
        if (onConnect != null) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: AppSecondaryButton(
              buttonText: 'Connect',
              leadingIcon: Icons.person_add_alt_1_outlined,
              onPressed: onConnect!,
            ),
          ),
        ],
      ],
    );
  }
}

class _DeveloperMatchReasonsSheet extends StatelessWidget {
  const _DeveloperMatchReasonsSheet({
    required this.developer,
    required this.onViewProfile,
  });

  final DeveloperModel developer;
  final VoidCallback onViewProfile;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final score = developer.matchPercent;
    final scoreColor = score >= 80
        ? c.success
        : score >= 60
        ? c.primary
        : c.warning;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: c.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Why you match with ${developer.name.split(' ').first}',
                        style: AppStyles.title16Bold(context),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${developer.role} • ${developer.level}',
                        style: AppStyles.body12Secondary(context),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: scoreColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$score% Match',
                    style: AppStyles.body12Bold(context, color: scoreColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            for (final item in developer.matchReasons)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ReasonRow(item: item),
              ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: AppSecondaryButton(
                buttonText: 'View Full Profile',
                trailingIcon: Icons.arrow_forward_rounded,
                onPressed: onViewProfile,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReasonRow extends StatelessWidget {
  const _ReasonRow({required this.item});

  final MatchReasonItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ratio = item.maxScore > 0
        ? (item.score / item.maxScore).clamp(0.0, 1.0)
        : 0.0;
    final barColor = ratio >= 0.75
        ? c.success
        : ratio >= 0.5
        ? c.primary
        : c.warning;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(item.title, style: AppStyles.body13Bold(context)),
              ),
              Text(
                '${item.score}/${item.maxScore}',
                style: AppStyles.body12Bold(context, color: barColor),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 5,
              backgroundColor: c.border.withValues(alpha: 0.45),
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: 6),
          Text(item.detail, style: AppStyles.body12Secondary(context)),
        ],
      ),
    );
  }
}
