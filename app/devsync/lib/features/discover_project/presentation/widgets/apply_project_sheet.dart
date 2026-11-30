import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/services/ai/n8n_ai_service.dart';
import 'package:devsync/core/shared/buttons/app_primary_button.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/discover_project/data/model/project_model.dart';
import 'package:devsync/features/profile/presentation/cubit/profile_controller.dart';
import 'package:devsync/features/subscription/presentation/cubit/subscription_cubit.dart';
import 'package:flutter/material.dart';

// Opens a join-request sheet with an AI Pitch Writer button.
Future<String?> showApplyProjectSheet(
  BuildContext context, {
  required ProjectModel project,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ApplyProjectSheet(project: project),
  );
}

class _ApplyProjectSheet extends StatefulWidget {
  const _ApplyProjectSheet({required this.project});

  final ProjectModel project;

  @override
  State<_ApplyProjectSheet> createState() => _ApplyProjectSheetState();
}

class _ApplyProjectSheetState extends State<_ApplyProjectSheet> {
  final TextEditingController _pitchCtrl = TextEditingController();
  bool _generating = false;

  @override
  void dispose() {
    _pitchCtrl.dispose();
    super.dispose();
  }

  Future<void> _writeWithAi() async {
    if (_generating) return;
    if (ServiceLocator.isRegistered<SubscriptionCubit>()) {
      final allowed = await ServiceLocator.get<SubscriptionCubit>()
          .guardAiFeature(context, featureName: 'AI Pitch Writer');
      if (!allowed || !mounted) return;
    }
    setState(() => _generating = true);
    final profile = ServiceLocator.isRegistered<ProfileController>()
        ? ServiceLocator.get<ProfileController>()
        : null;
    final pitch = await ServiceLocator.get<N8nAiService>()
        .generateApplicationPitch(
          developer: {
            'name': profile?.displayName ?? 'Developer',
            'track': profile?.track ?? '',
            'level': profile?.level ?? '',
            'skills': [
              ...?profile?.languages.keys,
              ...?profile?.frameworks,
              ...?profile?.customSkills,
            ].take(8).toList(),
          },
          project: {
            'title': widget.project.title,
            'description': widget.project.description,
            'skills': widget.project.tags,
          },
        );
    if (!mounted) return;
    setState(() {
      _generating = false;
      _pitchCtrl.text = pitch;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
        decoration: BoxDecoration(
          color: c.backgroundPrimary,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: c.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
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
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Apply to ${widget.project.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyles.title15Bold(context),
                  ),
                ),
                TextButton.icon(
                  onPressed: _generating ? null : _writeWithAi,
                  style: TextButton.styleFrom(
                    backgroundColor: c.subtleBlueSurface,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: _generating
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          Icons.auto_awesome_rounded,
                          size: 15,
                          color: c.primary,
                        ),
                  label: Text(
                    _generating ? 'Writing...' : 'Write with AI',
                    style: AppStyles.body11Bold(context, color: c.primary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _pitchCtrl,
              minLines: 3,
              maxLines: 5,
              maxLength: 350,
              style: AppStyles.body13Primary(context),
              decoration: InputDecoration(
                hintText:
                    'Briefly share why you\'re a great fit for this team (optional)...',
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
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: AppPrimaryButton(
                buttonText: 'Send Join Request',
                trailingIcon: Icons.send_rounded,
                isDisabled: false,
                onPressed: () =>
                    Navigator.of(context).pop(_pitchCtrl.text.trim()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
