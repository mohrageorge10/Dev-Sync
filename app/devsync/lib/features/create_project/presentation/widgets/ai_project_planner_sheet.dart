import 'package:devsync/core/animations/app_shimmer.dart';
import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/services/ai/ai_project_plan.dart';
import 'package:devsync/core/services/ai/n8n_ai_service.dart';
import 'package:devsync/core/services/firebase/firebase_auth_service.dart';
import 'package:devsync/core/services/firebase/firebase_constants.dart';
import 'package:devsync/core/services/firebase/firestore_service.dart';
import 'package:devsync/core/shared/buttons/app_primary_button.dart';
import 'package:devsync/core/shared/feedback/app_feedback.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/core/utils/devsync_enums.dart';
import 'package:devsync/features/create_project/data/model/track_catalog.dart';
import 'package:devsync/features/subscription/presentation/cubit/subscription_cubit.dart';
import 'package:devsync/features/subscription/presentation/widgets/pro_badge.dart';
import 'package:flutter/material.dart';

// Opens the AI Project Planner sheet and returns the chosen plan.
Future<AiProjectPlan?> showAiProjectPlannerSheet(
  BuildContext context, {
  required UserTrack ownerTrack,
  String initialIdea = '',
}) {
  return showModalBottomSheet<AiProjectPlan>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AiProjectPlannerSheet(
      ownerTrack: ownerTrack,
      initialIdea: initialIdea,
    ),
  );
}

class _AiProjectPlannerSheet extends StatefulWidget {
  const _AiProjectPlannerSheet({
    required this.ownerTrack,
    required this.initialIdea,
  });

  final UserTrack ownerTrack;
  final String initialIdea;

  @override
  State<_AiProjectPlannerSheet> createState() => _AiProjectPlannerSheetState();
}

class _AiProjectPlannerSheetState extends State<_AiProjectPlannerSheet> {
  late final TextEditingController _ideaCtrl = TextEditingController(
    text: widget.initialIdea,
  );
  bool _loading = false;
  AiProjectPlan? _plan;
  bool? _feedbackHelpful;

  @override
  void dispose() {
    _ideaCtrl.dispose();
    super.dispose();
  }

  Future<void> _ratePlan(bool helpful) async {
    final plan = _plan;
    if (plan == null || _feedbackHelpful == helpful) return;
    setState(() => _feedbackHelpful = helpful);
    try {
      final uid = ServiceLocator.get<FirebaseAuthService>().currentUserId;
      if (uid == null) return;
      final fs = ServiceLocator.get<FirestoreService>();
      await fs.addDocument(
        collectionPath: FirebaseConstants.feedbackCollection,
        data: {
          FirebaseConstants.fieldUid: uid,
          FirebaseConstants.fieldKind: 'planner',
          FirebaseConstants.fieldHelpful: helpful,
          'idea': _ideaCtrl.text.trim(),
          'generatedTitle': plan.title,
          'fromN8n': plan.fromN8n,
          FirebaseConstants.fieldCreatedAt: fs.serverTimestamp,
        },
      );
    } catch (_) {}
  }

  Future<void> _generate() async {
    final idea = _ideaCtrl.text.trim();
    if (idea.length < 6) {
      AppFeedback.show(
        context,
        message: 'Describe your idea in a few words first.',
        type: AppFeedbackType.info,
      );
      return;
    }
    if (ServiceLocator.isRegistered<SubscriptionCubit>()) {
      final allowed = await ServiceLocator.get<SubscriptionCubit>()
          .guardAiFeature(context, featureName: 'AI Project Planner');
      if (!allowed || !mounted) return;
    }
    setState(() {
      _loading = true;
      _plan = null;
      _feedbackHelpful = null;
    });
    final plan = await ServiceLocator.get<N8nAiService>().generateProjectPlan(
      idea: idea,
      ownerTrack: widget.ownerTrack,
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _plan = plan;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.48,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, scrollCtrl) => Container(
          decoration: BoxDecoration(
            color: c.backgroundPrimary,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: c.border),
          ),
          child: ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const AiQuotaBanner(),
              const SizedBox(height: 10),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c.subtleBlueSurface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      color: c.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AI Project Planner',
                          style: AppStyles.title16Bold(context),
                        ),
                        Text(
                          'Turn a rough idea into a full project & team blueprint.',
                          style: AppStyles.body12Secondary(context),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _ideaCtrl,
                minLines: 2,
                maxLines: 4,
                textInputAction: TextInputAction.done,
                style: AppStyles.body13Primary(context),
                decoration: InputDecoration(
                  hintText:
                      'e.g. A study buddy app with Pomodoro rooms, AI flashcards, and leaderboards...',
                  hintStyle: AppStyles.body12Secondary(context),
                  filled: true,
                  fillColor: c.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: c.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: c.border),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: AppPrimaryButton(
                  buttonText: _loading
                      ? 'Generating blueprint...'
                      : (_plan == null ? 'Generate Plan with AI' : 'Regenerate'),
                  leadingIcon: Icons.auto_awesome_rounded,
                  isDisabled: _loading,
                  onPressed: _generate,
                ),
              ),
              if (_loading) ...[
                const SizedBox(height: 16),
                const ProjectCardShimmer(),
              ] else if (_plan != null) ...[
                const SizedBox(height: 18),
                _PlanPreviewCard(
                  plan: _plan!,
                  feedbackHelpful: _feedbackHelpful,
                  onRate: _ratePlan,
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: AppPrimaryButton(
                    buttonText: 'Apply to Project & Team',
                    leadingIcon: Icons.check_circle_outline_rounded,
                    isDisabled: false,
                    onPressed: () => Navigator.of(context).pop(_plan),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanPreviewCard extends StatelessWidget {
  const _PlanPreviewCard({
    required this.plan,
    required this.feedbackHelpful,
    required this.onRate,
  });

  final AiProjectPlan plan;
  final bool? feedbackHelpful;
  final ValueChanged<bool> onRate;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.primary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(plan.title, style: AppStyles.title15Bold(context)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: c.subtleBlueSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  plan.fromN8n ? 'n8n AI' : 'Smart Plan',
                  style: AppStyles.caption10Bold(context, color: c.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(plan.description, style: AppStyles.body12Secondary(context)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _Pill(label: plan.difficulty.name.toUpperCase()),
              _Pill(label: '~${plan.estimatedDays} days'),
              _Pill(label: '${plan.tracks.length} tracks'),
            ],
          ),
          if (plan.tracks.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Recommended Squad', style: AppStyles.body12Bold(context)),
            const SizedBox(height: 6),
            for (final t in plan.tracks)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      TrackCatalog.byId(t.trackId).icon,
                      size: 16,
                      color: c.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${TrackCatalog.byId(t.trackId).name} (×${t.people}) — ${t.skills.join(', ')}',
                        style: AppStyles.body12Secondary(context),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (plan.starterTasks.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Starter Milestones', style: AppStyles.body12Bold(context)),
            const SizedBox(height: 4),
            for (final task in plan.starterTasks)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '• $task',
                  style: AppStyles.body11Secondary(context),
                ),
              ),
          ],
          const SizedBox(height: 10),
          Divider(height: 1, color: c.border),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  feedbackHelpful == null
                      ? 'Was this AI plan helpful?'
                      : 'Thanks for your feedback!',
                  style: AppStyles.body11Secondary(context),
                ),
              ),
              _FeedbackChip(
                icon: Icons.thumb_up_alt_outlined,
                selected: feedbackHelpful == true,
                onTap: () => onRate(true),
              ),
              const SizedBox(width: 6),
              _FeedbackChip(
                icon: Icons.thumb_down_alt_outlined,
                selected: feedbackHelpful == false,
                onTap: () => onRate(false),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeedbackChip extends StatelessWidget {
  const _FeedbackChip({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? c.primary : c.backgroundPrimary,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? c.primary : c.border),
        ),
        child: Icon(
          icon,
          size: 15,
          color: selected ? c.onPrimary : c.textSecondary,
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: c.backgroundPrimary,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.border),
      ),
      child: Text(label, style: AppStyles.caption10Bold(context)),
    );
  }
}
