import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/routing/app_routes.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/subscription/data/models/subscription_model.dart';
import 'package:devsync/features/subscription/presentation/cubit/subscription_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// Displays either the gradient PRO badge or a clean FREE badge (tappable to open Plans).
class PlanBadge extends StatelessWidget {
  const PlanBadge({
    super.key,
    required this.isPro,
    this.compact = true,
    this.onTap,
  });

  final bool isPro;
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final badge = isPro
        ? ProBadge(compact: compact)
        : Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 7 : 9,
              vertical: compact ? 2 : 3,
            ),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.border),
            ),
            child: Text(
              'FREE',
              style: (compact
                      ? AppStyles.caption10Bold(context, color: c.textSecondary)
                      : AppStyles.body11Bold(context, color: c.textSecondary))
                  .copyWith(letterSpacing: 0.4),
            ),
          );

    if (onTap == null) return badge;
    return GestureDetector(onTap: onTap, child: badge);
  }
}

// Compact gradient PRO badge displayed next to Pro user names.
class ProBadge extends StatelessWidget {
  const ProBadge({super.key, this.compact = true});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [c.primary, const Color(0xFF7C3AED)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.workspace_premium_rounded,
            size: compact ? 11 : 13,
            color: Colors.white,
          ),
          const SizedBox(width: 3),
          Text(
            'PRO',
            style: (compact
                    ? AppStyles.caption10Bold(context, color: Colors.white)
                    : AppStyles.body11Bold(context, color: Colors.white))
                .copyWith(letterSpacing: 0.4),
          ),
        ],
      ),
    );
  }
}

// Subtle inline banner showing remaining free daily AI credits (hidden for Pro users).
class AiQuotaBanner extends StatelessWidget {
  const AiQuotaBanner({super.key});

  @override
  Widget build(BuildContext context) {
    if (!ServiceLocator.isRegistered<SubscriptionCubit>()) {
      return const SizedBox.shrink();
    }
    final cubit = ServiceLocator.get<SubscriptionCubit>();
    return BlocBuilder<SubscriptionCubit, SubscriptionModel>(
      bloc: cubit,
      builder: (context, sub) {
        if (sub.isPro) return const SizedBox.shrink();
        final c = context.colors;
        final left = sub.remainingAiCredits;
        final accent = left == 0 ? c.error : c.primary;

        return InkWell(
          onTap: () => Navigator.of(context).pushNamed(AppRoutes.upgradePro),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accent.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                Icon(Icons.auto_awesome_rounded, size: 15, color: accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    left == 0
                        ? 'Daily free AI limit reached (0/${SubscriptionModel.freeAiDailyLimit})'
                        : '$left/${SubscriptionModel.freeAiDailyLimit} free AI credits left today',
                    style: AppStyles.body11Medium(context, color: accent),
                  ),
                ),
                const SizedBox(width: 8),
                const ProBadge(),
              ],
            ),
          ),
        );
      },
    );
  }
}
