import 'package:devsync/core/animations/app_fade_slide.dart';
import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/shared/app_bar/custom_app_bar.dart';
import 'package:devsync/core/shared/buttons/app_primary_button.dart';
import 'package:devsync/core/shared/buttons/app_secondary_button.dart';
import 'package:devsync/core/shared/feedback/app_feedback.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/subscription/data/models/subscription_model.dart';
import 'package:devsync/features/subscription/presentation/cubit/subscription_cubit.dart';
import 'package:devsync/features/subscription/presentation/widgets/demo_checkout_sheet.dart';
import 'package:devsync/features/subscription/presentation/widgets/pro_badge.dart';
import 'package:devsync/features/subscription/presentation/widgets/upgrade_pro_sections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// Plans & Billing screen contrasting Free vs Pro with animated transitions.
class UpgradeProScreen extends StatefulWidget {
  const UpgradeProScreen({super.key, this.reasonMessage});

  final String? reasonMessage;

  @override
  State<UpgradeProScreen> createState() => _UpgradeProScreenState();
}

class _UpgradeProScreenState extends State<UpgradeProScreen> {
  BillingCycle _selectedCycle = BillingCycle.yearly;
  bool _processing = false;

  SubscriptionCubit get _cubit => ServiceLocator.get<SubscriptionCubit>();

  Future<void> _openDemoCheckout() async {
    final confirmed = await DemoCheckoutSheet.show(context, _selectedCycle);
    if (confirmed != true || !mounted) return;

    setState(() => _processing = true);
    try {
      await _cubit.upgradeToPro(_selectedCycle);
      if (!mounted) return;
      AppFeedback.show(
        context,
        message: 'Welcome to DevSync Pro! Unlimited AI & Projects unlocked.',
        type: AppFeedbackType.success,
      );
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      AppFeedback.show(
        context,
        message: 'Could not activate Pro. Please try again.',
        type: AppFeedbackType.error,
      );
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _downgradeToFree() async {
    setState(() => _processing = true);
    try {
      await _cubit.downgradeToFree();
      if (!mounted) return;
      AppFeedback.show(
        context,
        message: 'Switched back to the Free Plan.',
        type: AppFeedbackType.info,
      );
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'Active';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.surface,
      appBar: CustomAppBar(
        title: 'Plans & Billing',
        showActions: false,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: 20, color: c.textPrimary),
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: BlocBuilder<SubscriptionCubit, SubscriptionModel>(
        bloc: _cubit,
        builder: (context, sub) {
          final isYearly = _selectedCycle == BillingCycle.yearly;
          final priceLabel = isYearly
              ? '\$${SubscriptionModel.yearlyPriceUsd.toStringAsFixed(0)}/yr'
              : '\$${SubscriptionModel.monthlyPriceUsd.toStringAsFixed(0)}/mo';

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              if (widget.reasonMessage != null && !sub.isPro)
                AppFadeSlide(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: c.warning.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: c.warning.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 18,
                          color: c.warning,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            widget.reasonMessage!,
                            style: AppStyles.body12Medium(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              AppFadeSlide(child: ProHeroBanner(isPro: sub.isPro)),
              const SizedBox(height: 16),
              if (sub.isPro)
                AppFadeSlide(
                  delay: const Duration(milliseconds: 60),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: c.backgroundPrimary,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: c.primary.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Current Plan',
                              style: AppStyles.title15Bold(context),
                            ),
                            const Spacer(),
                            const ProBadge(compact: false),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Billing: ${sub.billingLabel} • Renews ${_formatDate(sub.expiresAt)}',
                          style: AppStyles.body12Secondary(context),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'All AI tools, unlimited projects, priority discovery boost, and full AI matches are active.',
                          style: AppStyles.body12Secondary(context),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: AppSecondaryButton(
                            buttonText: _processing
                                ? 'Updating...'
                                : 'Switch to Free Plan',
                            onPressed: _processing ? () {} : _downgradeToFree,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                AppFadeSlide(
                  delay: const Duration(milliseconds: 60),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: ProBillingToggle(
                      selected: _selectedCycle,
                      onChanged: (v) => setState(() => _selectedCycle = v),
                    ),
                  ),
                ),
              const AppFadeSlide(
                delay: Duration(milliseconds: 120),
                child: ProComparisonTable(),
              ),
              if (!sub.isPro) ...[
                const SizedBox(height: 20),
                AppFadeSlide(
                  delay: const Duration(milliseconds: 170),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: AppPrimaryButton(
                          buttonText: _processing
                              ? 'Activating Pro...'
                              : 'Upgrade to Pro • $priceLabel',
                          leadingIcon: Icons.workspace_premium_rounded,
                          isDisabled: _processing,
                          onPressed: _openDemoCheckout,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Cancel anytime • Instant activation in Demo Checkout',
                        style: AppStyles.caption10Secondary(context),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
