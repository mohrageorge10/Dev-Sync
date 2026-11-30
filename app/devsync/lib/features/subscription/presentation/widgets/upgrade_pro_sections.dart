import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/subscription/data/models/subscription_model.dart';
import 'package:devsync/features/subscription/presentation/widgets/pro_badge.dart';
import 'package:flutter/material.dart';

// Gradient hero header for Plans & Billing screen.
class ProHeroBanner extends StatelessWidget {
  const ProHeroBanner({super.key, required this.isPro});

  final bool isPro;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.primary, const Color(0xFF7C3AED)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.workspace_premium_rounded,
                  size: 14,
                  color: Colors.white,
                ),
                const SizedBox(width: 5),
                Text(
                  isPro ? 'PRO MEMBER ACTIVE' : 'UPGRADE TO PRO',
                  style: AppStyles.caption10Bold(context, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            isPro
                ? 'You have unlimited access to DevSync AI'
                : 'Build faster with Unlimited AI & Projects',
            style: AppStyles.h2(context).copyWith(color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            'Unlock unlimited AI Project Planner, Sprint Tasks, Candidate Fit, Chat Summaries, Priority Discovery Boost, and your Pro Badge.',
            style: AppStyles.body12Medium(
              context,
              color: Colors.white.withValues(alpha: 0.88),
            ),
          ),
        ],
      ),
    );
  }
}

// Monthly vs Yearly billing selector cards.
class ProBillingToggle extends StatelessWidget {
  const ProBillingToggle({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final BillingCycle selected;
  final ValueChanged<BillingCycle> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Expanded(
          child: _PlanOptionCard(
            title: 'Monthly',
            price: '\$${SubscriptionModel.monthlyPriceUsd.toStringAsFixed(0)}',
            subtitle: 'per month',
            selected: selected == BillingCycle.monthly,
            onTap: () => onChanged(BillingCycle.monthly),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _PlanOptionCard(
            title: 'Yearly',
            price: '\$${SubscriptionModel.yearlyPriceUsd.toStringAsFixed(0)}',
            subtitle: 'per year',
            badge: 'Save 27%',
            badgeColor: c.success,
            selected: selected == BillingCycle.yearly,
            onTap: () => onChanged(BillingCycle.yearly),
          ),
        ),
      ],
    );
  }
}

class _PlanOptionCard extends StatelessWidget {
  const _PlanOptionCard({
    required this.title,
    required this.price,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.badge,
    this.badgeColor,
  });

  final String title;
  final String price;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? c.subtleBlueSurface : c.backgroundPrimary,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? c.primary : c.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(title, style: AppStyles.body13Bold(context)),
                const Spacer(),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: (badgeColor ?? c.success).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      badge!,
                      style: AppStyles.caption10Bold(
                        context,
                        color: badgeColor ?? c.success,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              price,
              style: AppStyles.h2(context).copyWith(
                color: selected ? c.primary : c.textPrimary,
              ),
            ),
            Text(subtitle, style: AppStyles.caption10Secondary(context)),
          ],
        ),
      ),
    );
  }
}

// Feature comparison card contrasting Free and Pro tiers.
class ProComparisonTable extends StatelessWidget {
  const ProComparisonTable({super.key});

  static const _rows = [
    ('Active Owned Projects', 'Up to 2', 'Unlimited'),
    ('AI Tools Daily Credits', '5 / day', 'Unlimited'),
    ('AI Match Recommendations', 'Top 3', 'All Matches'),
    ('Profile Discovery Boost', 'Standard', 'Priority Top'),
    ('Verified PRO Badge', '—', 'Included'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.backgroundPrimary,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                flex: 5,
                child: Text('Feature', style: AppStyles.body12Bold(context)),
              ),
              Expanded(
                flex: 2,
                child: Center(
                  child: Text('Free', style: AppStyles.body12Secondary(context)),
                ),
              ),
              const Expanded(
                flex: 3,
                child: Center(child: ProBadge()),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(height: 1, color: c.border),
          for (final row in _rows) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(row.$1, style: AppStyles.body12Medium(context)),
                  ),
                  Expanded(
                    flex: 2,
                    child: Center(
                      child: Text(
                        row.$2,
                        style: AppStyles.body11Secondary(context),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Center(
                      child: Text(
                        row.$3,
                        style: AppStyles.body11Bold(context, color: c.primary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (row != _rows.last) Divider(height: 1, color: c.border),
          ],
        ],
      ),
    );
  }
}
