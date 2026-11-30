import 'package:devsync/core/shared/buttons/app_primary_button.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/subscription/data/models/subscription_model.dart';
import 'package:devsync/features/subscription/presentation/widgets/pro_badge.dart';
import 'package:flutter/material.dart';

// Demo checkout bottom sheet for instant Pro activation during testing and demos.
class DemoCheckoutSheet extends StatefulWidget {
  const DemoCheckoutSheet({super.key, required this.cycle});

  final BillingCycle cycle;

  static Future<bool?> show(BuildContext context, BillingCycle cycle) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.backgroundPrimary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DemoCheckoutSheet(cycle: cycle),
    );
  }

  @override
  State<DemoCheckoutSheet> createState() => _DemoCheckoutSheetState();
}

class _DemoCheckoutSheetState extends State<DemoCheckoutSheet> {
  String _method = 'card';
  bool _submitting = false;

  Future<void> _pay() async {
    setState(() => _submitting = true);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isYearly = widget.cycle == BillingCycle.yearly;
    final total = isYearly
        ? '\$${SubscriptionModel.yearlyPriceUsd.toStringAsFixed(2)} / year'
        : '\$${SubscriptionModel.monthlyPriceUsd.toStringAsFixed(2)} / month';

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
            const SizedBox(height: 16),
            Row(
              children: [
                Text('Checkout', style: AppStyles.h3(context)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: c.subtleBlueSurface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Demo Mode',
                    style: AppStyles.caption10Bold(context, color: c.primary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.border),
              ),
              child: Row(
                children: [
                  const ProBadge(compact: false),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isYearly ? 'DevSync Pro (Yearly)' : 'DevSync Pro (Monthly)',
                      style: AppStyles.body13Bold(context),
                    ),
                  ),
                  Text(
                    total,
                    style: AppStyles.body13Bold(context, color: c.primary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text('Payment Method', style: AppStyles.body12Bold(context)),
            const SizedBox(height: 8),
            _PaymentMethodTile(
              icon: Icons.credit_card_rounded,
              title: 'Visa •••• 4242',
              subtitle: 'Instant test card (no real charge)',
              selected: _method == 'card',
              onTap: () => setState(() => _method = 'card'),
            ),
            const SizedBox(height: 8),
            _PaymentMethodTile(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Mobile Wallet / InstaPay',
              subtitle: 'Simulated local wallet checkout',
              selected: _method == 'wallet',
              onTap: () => setState(() => _method = 'wallet'),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: AppPrimaryButton(
                buttonText:
                    _submitting ? 'Confirming...' : 'Confirm & Activate Pro',
                leadingIcon: Icons.lock_outline_rounded,
                isDisabled: _submitting,
                onPressed: _pay,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentMethodTile extends StatelessWidget {
  const _PaymentMethodTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? c.subtleBlueSurface : c.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? c.primary : c.border),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: selected ? c.primary : c.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppStyles.body13Bold(context)),
                  Text(subtitle, style: AppStyles.body11Secondary(context)),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              size: 18,
              color: selected ? c.primary : c.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
