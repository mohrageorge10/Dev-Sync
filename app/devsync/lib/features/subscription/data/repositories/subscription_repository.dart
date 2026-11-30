import 'package:devsync/core/services/firebase/firebase_auth_service.dart';
import 'package:devsync/core/services/firebase/firebase_constants.dart';
import 'package:devsync/core/services/firebase/firestore_service.dart';
import 'package:devsync/features/subscription/data/models/subscription_model.dart';

// Persists and streams user subscription plan and daily AI quota in Firestore.
class SubscriptionRepository {
  SubscriptionRepository({
    required FirestoreService firestoreService,
    required FirebaseAuthService authService,
  }) : _firestore = firestoreService,
       _auth = authService;

  final FirestoreService _firestore;
  final FirebaseAuthService _auth;

  // Real-time stream of the signed-in user's subscription document.
  Stream<SubscriptionModel> watchSubscription() {
    final uid = _auth.currentUserId;
    if (uid == null) return Stream.value(const SubscriptionModel());
    return _firestore
        .documentStream(
          collectionPath: FirebaseConstants.usersCollection,
          docId: uid,
        )
        .map((doc) {
          if (doc == null) return const SubscriptionModel();
          final raw = doc['subscription'];
          if (raw is Map) {
            return SubscriptionModel.fromMap(Map<String, dynamic>.from(raw));
          }
          if (doc['isPro'] == true) {
            return const SubscriptionModel(plan: SubscriptionPlan.pro);
          }
          return const SubscriptionModel();
        });
  }

  // One-time fetch of the signed-in user's subscription.
  Future<SubscriptionModel> fetchSubscription() async {
    final uid = _auth.currentUserId;
    if (uid == null) return const SubscriptionModel();
    try {
      final doc = await _firestore.getDocument(
        collectionPath: FirebaseConstants.usersCollection,
        docId: uid,
      );
      if (doc == null) return const SubscriptionModel();
      final raw = doc['subscription'];
      if (raw is Map) {
        return SubscriptionModel.fromMap(Map<String, dynamic>.from(raw));
      }
      if (doc['isPro'] == true) {
        return const SubscriptionModel(plan: SubscriptionPlan.pro);
      }
      return const SubscriptionModel();
    } catch (_) {
      return const SubscriptionModel();
    }
  }

  // Upgrade the current user to DevSync Pro (Monthly or Yearly).
  Future<SubscriptionModel> upgradeToPro(BillingCycle cycle) async {
    final uid = _auth.currentUserId;
    final now = DateTime.now();
    final expires = cycle == BillingCycle.yearly
        ? now.add(const Duration(days: 365))
        : now.add(const Duration(days: 30));
    final updated = SubscriptionModel(
      plan: SubscriptionPlan.pro,
      billingCycle: cycle,
      startedAt: now,
      expiresAt: expires,
      aiUsageDate: SubscriptionModel.todayKey(now),
      aiUsageCount: 0,
    );

    if (uid != null) {
      await _firestore.setDocument(
        collectionPath: FirebaseConstants.usersCollection,
        docId: uid,
        data: {
          'isPro': true,
          'subscription': updated.toMap(),
        },
        merge: true,
      );
    }
    return updated;
  }

  // Downgrade back to Free plan (cancel subscription / demo toggle).
  Future<SubscriptionModel> downgradeToFree() async {
    final uid = _auth.currentUserId;
    final updated = SubscriptionModel(
      plan: SubscriptionPlan.free,
      billingCycle: BillingCycle.monthly,
      aiUsageDate: SubscriptionModel.todayKey(),
      aiUsageCount: 0,
    );

    if (uid != null) {
      await _firestore.setDocument(
        collectionPath: FirebaseConstants.usersCollection,
        docId: uid,
        data: {
          'isPro': false,
          'subscription': updated.toMap(),
        },
        merge: true,
      );
    }
    return updated;
  }

  // Increment today's AI usage count for Free users.
  Future<SubscriptionModel> recordAiUsage(SubscriptionModel current) async {
    if (current.isPro) return current;
    final uid = _auth.currentUserId;
    final today = SubscriptionModel.todayKey();
    final nextCount =
        (current.aiUsageDate == today ? current.aiUsageCount : 0) + 1;
    final updated = current.copyWith(
      aiUsageDate: today,
      aiUsageCount: nextCount,
    );

    if (uid != null) {
      try {
        await _firestore.setDocument(
          collectionPath: FirebaseConstants.usersCollection,
          docId: uid,
          data: {
            'subscription': updated.toMap(),
          },
          merge: true,
        );
      } catch (_) {}
    }
    return updated;
  }
}
