import 'package:devsync/features/subscription/data/models/subscription_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SubscriptionModel', () {
    test('defaults to Free plan with full daily AI credits', () {
      const sub = SubscriptionModel();
      expect(sub.isPro, isFalse);
      expect(sub.remainingAiCredits, SubscriptionModel.freeAiDailyLimit);
      expect(sub.canUseAi, isTrue);
      expect(sub.canCreateProject(1), isTrue);
      expect(sub.canCreateProject(2), isFalse);
    });

    test('tracks daily AI usage and resets automatically on a new day', () {
      final today = SubscriptionModel.todayKey();
      final usedToday = SubscriptionModel(
        aiUsageDate: today,
        aiUsageCount: SubscriptionModel.freeAiDailyLimit,
      );
      expect(usedToday.remainingAiCredits, 0);
      expect(usedToday.canUseAi, isFalse);

      const usedYesterday = SubscriptionModel(
        aiUsageDate: '2020-01-01',
        aiUsageCount: 5,
      );
      expect(usedYesterday.todayAiUsed, 0);
      expect(usedYesterday.remainingAiCredits, SubscriptionModel.freeAiDailyLimit);
      expect(usedYesterday.canUseAi, isTrue);
    });

    test('Pro plan grants unlimited AI and projects while active', () {
      final pro = SubscriptionModel(
        plan: SubscriptionPlan.pro,
        billingCycle: BillingCycle.yearly,
        expiresAt: DateTime.now().add(const Duration(days: 30)),
      );
      expect(pro.isPro, isTrue);
      expect(pro.canUseAi, isTrue);
      expect(pro.canCreateProject(10), isTrue);
      expect(pro.planLabel, 'DevSync Pro');
    });

    test('expired Pro plan falls back to non-Pro permissions', () {
      final expired = SubscriptionModel(
        plan: SubscriptionPlan.pro,
        expiresAt: DateTime.now().subtract(const Duration(days: 1)),
      );
      expect(expired.isPro, isFalse);
      expect(expired.canCreateProject(3), isFalse);
    });
  });
}
