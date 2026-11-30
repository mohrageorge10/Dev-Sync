import 'package:devsync/core/animations/app_shimmer.dart';
import 'package:devsync/core/services/ai/n8n_ai_service.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:flutter/material.dart';

// Displays AI candidate evaluation (match score, best role, strengths & notes) on Invite Developer.
class AiCandidateFitCard extends StatelessWidget {
  const AiCandidateFitCard({
    super.key,
    required this.fit,
    required this.isLoading,
    required this.onRefresh,
    this.onApplyRecommendedRole,
    this.isRecommendedRoleSelected = false,
  });

  final AiCandidateFit? fit;
  final bool isLoading;
  final VoidCallback onRefresh;
  final VoidCallback? onApplyRecommendedRole;
  final bool isRecommendedRoleSelected;

  Color _scoreColor(AppColors c, int score) {
    if (score >= 80) return c.success;
    if (score >= 60) return c.primary;
    return c.warning;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: c.primary.withValues(alpha: 0.28),
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            c.subtleBlueSurface.withValues(alpha: 0.55),
            c.surface,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: c.subtleBlueSurface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 16,
                  color: c.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'AI Fit Analysis',
                  style: AppStyles.body14Bold(context),
                ),
              ),
              if (fit != null && !isLoading)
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
                  child: Text(
                    fit!.fromN8n ? 'AI Live' : 'Smart Fit',
                    style: AppStyles.caption10Secondary(context),
                  ),
                ),
              const SizedBox(width: 4),
              InkWell(
                onTap: isLoading ? null : onRefresh,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.refresh_rounded,
                    size: 18,
                    color: isLoading ? c.border : c.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (isLoading)
            const _AiFitLoadingBody()
          else if (fit != null)
            _AiFitLoadedBody(
              fit: fit!,
              scoreColor: _scoreColor(c, fit!.score),
              onApplyRecommendedRole: onApplyRecommendedRole,
              isRecommendedRoleSelected: isRecommendedRoleSelected,
            )
          else
            Text(
              'Select a project to evaluate how well this developer fits your open roles.',
              style: AppStyles.body12Secondary(context),
            ),
        ],
      ),
    );
  }
}

class _AiFitLoadingBody extends StatelessWidget {
  const _AiFitLoadingBody();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Analyzing skills, experience & best open role...',
          style: AppStyles.body12Secondary(context),
        ),
        const SizedBox(height: 10),
        const AppShimmer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppShimmerBox(width: double.infinity, height: 10, radius: 6),
              SizedBox(height: 10),
              AppShimmerBox(width: 200, height: 14, radius: 6),
              SizedBox(height: 6),
              AppShimmerBox(width: double.infinity, height: 12, radius: 6),
            ],
          ),
        ),
      ],
    );
  }
}

class _AiFitLoadedBody extends StatelessWidget {
  const _AiFitLoadedBody({
    required this.fit,
    required this.scoreColor,
    required this.onApplyRecommendedRole,
    required this.isRecommendedRoleSelected,
  });

  final AiCandidateFit fit;
  final Color scoreColor;
  final VoidCallback? onApplyRecommendedRole;
  final bool isRecommendedRoleSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final progress = (fit.score / 100).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: scoreColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${fit.score}% Match',
                style: AppStyles.body12Bold(context, color: scoreColor),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: RichText(
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                text: TextSpan(
                  style: AppStyles.body12Secondary(context),
                  children: [
                    const TextSpan(text: 'Best Role: '),
                    TextSpan(
                      text: fit.recommendedRole,
                      style: AppStyles.body12Bold(
                        context,
                        color: c.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (onApplyRecommendedRole != null && !isRecommendedRoleSelected)
              TextButton(
                onPressed: onApplyRecommendedRole,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Use Role',
                  style: AppStyles.body11Bold(context, color: c.primary),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: c.border.withValues(alpha: 0.5),
            valueColor: AlwaysStoppedAnimation<Color>(scoreColor),
          ),
        ),
        if (fit.summary.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            fit.summary,
            style: AppStyles.body12Secondary(context).copyWith(height: 1.45),
          ),
        ],
        if (fit.strengths.isNotEmpty) ...[
          const SizedBox(height: 10),
          for (final item in fit.strengths)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.check_circle_outline_rounded,
                      size: 14,
                      color: c.success,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item,
                      style: AppStyles.body12Medium(
                        context,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
        if (fit.considerations.isNotEmpty) ...[
          const SizedBox(height: 6),
          for (final note in fit.considerations)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.info_outline_rounded,
                      size: 14,
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      note,
                      style: AppStyles.body11Secondary(context),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
