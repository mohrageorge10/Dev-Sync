import 'dart:async';

import 'package:devsync/core/routing/app_routes.dart';
import 'package:devsync/features/subscription/data/models/subscription_model.dart';
import 'package:devsync/features/subscription/data/repositories/subscription_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// Global cubit tracking Free/Pro subscription status and enforcing daily AI / project limits.
class SubscriptionCubit extends Cubit<SubscriptionModel> {
  SubscriptionCubit({required SubscriptionRepository repository})
    : _repo = repository,
      super(const SubscriptionModel()) {
    startListening();
  }

  final SubscriptionRepository _repo;
  StreamSubscription<SubscriptionModel>? _sub;

  bool get isPro => state.isPro;
  int get remainingAiCredits => state.remainingAiCredits;

  // Start real-time subscription listener for the signed-in user.
  void startListening() {
    _sub?.cancel();
    _sub = _repo.watchSubscription().listen(
      (sub) {
        if (!isClosed) emit(sub);
      },
      onError: (_) {},
    );
  }

  // Reset subscription state on sign-out.
  void reset() {
    _sub?.cancel();
    _sub = null;
    if (!isClosed) emit(const SubscriptionModel());
  }

  // Upgrade to Pro and emit immediately.
  Future<void> upgradeToPro(BillingCycle cycle) async {
    final updated = await _repo.upgradeToPro(cycle);
    if (!isClosed) emit(updated);
  }

  // Cancel Pro and return to Free plan.
  Future<void> downgradeToFree() async {
    final updated = await _repo.downgradeToFree();
    if (!isClosed) emit(updated);
  }

  // Gate an AI action: consumes 1 daily credit on Free, or opens Paywall when exhausted.
  Future<bool> guardAiFeature(
    BuildContext context, {
    String? featureName,
  }) async {
    if (state.isPro) return true;
    if (state.canUseAi) {
      final updated = await _repo.recordAiUsage(state);
      if (!isClosed) emit(updated);
      return true;
    }
    if (!context.mounted) return false;
    final upgraded = await Navigator.of(context).pushNamed<bool>(
      AppRoutes.upgradePro,
      arguments: featureName != null
          ? 'You used all ${SubscriptionModel.freeAiDailyLimit} free daily AI credits. Upgrade to Pro for unlimited $featureName.'
          : 'You used all ${SubscriptionModel.freeAiDailyLimit} free daily AI credits. Upgrade to Pro for unlimited AI.',
    );
    return upgraded == true || state.isPro;
  }

  // Gate creating a new project when Free user already owns 2+ active projects.
  Future<bool> guardCreateProject(
    BuildContext context,
    int activeOwnedProjects,
  ) async {
    if (state.canCreateProject(activeOwnedProjects)) return true;
    if (!context.mounted) return false;
    final upgraded = await Navigator.of(context).pushNamed<bool>(
      AppRoutes.upgradePro,
      arguments:
          'Free plan supports up to ${SubscriptionModel.freeActiveProjectsLimit} active owned projects. Upgrade to Pro for unlimited projects.',
    );
    return upgraded == true || state.isPro;
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
