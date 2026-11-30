import 'package:cloud_firestore/cloud_firestore.dart';

// Available subscription tiers in DevSync.
enum SubscriptionPlan { free, pro }

// Billing cadence options for DevSync Pro.
enum BillingCycle { monthly, yearly }

// User subscription state and daily AI quota tracker.
class SubscriptionModel {
  const SubscriptionModel({
    this.plan = SubscriptionPlan.free,
    this.billingCycle = BillingCycle.monthly,
    this.startedAt,
    this.expiresAt,
    this.aiUsageDate = '',
    this.aiUsageCount = 0,
  });

  static const int freeAiDailyLimit = 5;
  static const int freeActiveProjectsLimit = 2;
  static const int freeMatchLimit = 3;
  static const double monthlyPriceUsd = 9.0;
  static const double yearlyPriceUsd = 79.0;

  final SubscriptionPlan plan;
  final BillingCycle billingCycle;
  final DateTime? startedAt;
  final DateTime? expiresAt;
  final String aiUsageDate;
  final int aiUsageCount;

  // Today's local date key (YYYY-MM-DD) used to reset free daily AI quota.
  static String todayKey([DateTime? now]) {
    final d = now ?? DateTime.now();
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  bool get isPro =>
      plan == SubscriptionPlan.pro &&
      (expiresAt == null || expiresAt!.isAfter(DateTime.now()));

  int get todayAiUsed => aiUsageDate == todayKey() ? aiUsageCount : 0;

  int get remainingAiCredits =>
      isPro ? 999 : (freeAiDailyLimit - todayAiUsed).clamp(0, freeAiDailyLimit);

  bool get canUseAi => isPro || remainingAiCredits > 0;

  bool canCreateProject(int activeOwnedProjects) =>
      isPro || activeOwnedProjects < freeActiveProjectsLimit;

  String get planLabel => isPro ? 'DevSync Pro' : 'Free Plan';

  String get billingLabel =>
      billingCycle == BillingCycle.yearly ? 'Yearly' : 'Monthly';

  factory SubscriptionModel.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const SubscriptionModel();
    final rawPlan = (map['plan'] ?? 'free').toString().toLowerCase();
    final rawCycle = (map['billingCycle'] ?? 'monthly').toString().toLowerCase();
    return SubscriptionModel(
      plan: rawPlan == 'pro' ? SubscriptionPlan.pro : SubscriptionPlan.free,
      billingCycle: rawCycle == 'yearly'
          ? BillingCycle.yearly
          : BillingCycle.monthly,
      startedAt: _parseDate(map['startedAt']),
      expiresAt: _parseDate(map['expiresAt']),
      aiUsageDate: (map['aiUsageDate'] ?? '').toString(),
      aiUsageCount: (map['aiUsageCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
    'plan': plan.name,
    'billingCycle': billingCycle.name,
    if (startedAt != null) 'startedAt': Timestamp.fromDate(startedAt!),
    if (expiresAt != null) 'expiresAt': Timestamp.fromDate(expiresAt!),
    'aiUsageDate': aiUsageDate,
    'aiUsageCount': aiUsageCount,
  };

  SubscriptionModel copyWith({
    SubscriptionPlan? plan,
    BillingCycle? billingCycle,
    DateTime? startedAt,
    DateTime? expiresAt,
    String? aiUsageDate,
    int? aiUsageCount,
  }) => SubscriptionModel(
    plan: plan ?? this.plan,
    billingCycle: billingCycle ?? this.billingCycle,
    startedAt: startedAt ?? this.startedAt,
    expiresAt: expiresAt ?? this.expiresAt,
    aiUsageDate: aiUsageDate ?? this.aiUsageDate,
    aiUsageCount: aiUsageCount ?? this.aiUsageCount,
  );

  static DateTime? _parseDate(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }
}
