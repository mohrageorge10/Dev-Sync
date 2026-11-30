import 'package:devsync/core/animations/app_shimmer.dart';
import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/services/ai/n8n_ai_service.dart';
import 'package:devsync/core/shared/buttons/app_primary_button.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/my_teams/data/models/models.dart';
import 'package:devsync/features/subscription/presentation/cubit/subscription_cubit.dart';
import 'package:devsync/features/subscription/presentation/widgets/pro_badge.dart';
import 'package:flutter/material.dart';

// Opens a bottom sheet that generates sprint tasks via n8n Gemini AI.
Future<List<AiTaskDraft>?> showAiTaskGeneratorSheet(
  BuildContext context, {
  required Team team,
}) {
  return showModalBottomSheet<List<AiTaskDraft>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AiTaskGeneratorSheet(team: team),
  );
}

class _AiTaskGeneratorSheet extends StatefulWidget {
  const _AiTaskGeneratorSheet({required this.team});

  final Team team;

  @override
  State<_AiTaskGeneratorSheet> createState() => _AiTaskGeneratorSheetState();
}

class _AiTaskGeneratorSheetState extends State<_AiTaskGeneratorSheet> {
  bool _loading = true;
  bool _fromN8n = false;
  List<AiTaskDraft> _tasks = const [];
  final Set<int> _selected = <int>{};

  @override
  void initState() {
    super.initState();
    _generate();
  }

  Future<void> _generate() async {
    if (ServiceLocator.isRegistered<SubscriptionCubit>()) {
      final allowed = await ServiceLocator.get<SubscriptionCubit>()
          .guardAiFeature(context, featureName: 'AI Sprint Tasks');
      if (!allowed || !mounted) return;
    }
    setState(() {
      _loading = true;
      _tasks = const [];
      _selected.clear();
    });
    final tracks = {
      ...widget.team.projectTracks,
      for (final m in widget.team.members)
        if (m.role.trim().isNotEmpty) m.role.trim(),
    }.toList();

    final res = await ServiceLocator.get<N8nAiService>().generateSprintTasks(
      teamName: widget.team.name,
      projectDescription: widget.team.subtitle,
      tracks: tracks,
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _fromN8n = res.fromN8n;
      _tasks = res.tasks;
      for (var i = 0; i < res.tasks.length; i++) {
        _selected.add(i);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return DraggableScrollableSheet(
      initialChildSize: 0.74,
      minChildSize: 0.48,
      maxChildSize: 0.92,
      expand: false,
      builder: (_, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: c.backgroundPrimary,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: c.border),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: c.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 12, 18, 0),
              child: AiQuotaBanner(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 14, 10),
              child: Row(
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
                        Row(
                          children: [
                            Text(
                              'AI Sprint Tasks',
                              style: AppStyles.title15Bold(context),
                            ),
                            if (!_loading) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: c.subtleBlueSurface,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  _fromN8n ? 'n8n AI' : 'Smart',
                                  style: AppStyles.caption10Bold(
                                    context,
                                    color: c.primary,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Text(
                          'Tailored sprint backlog for ${widget.team.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppStyles.body12Secondary(context),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Regenerate',
                    onPressed: _loading ? null : _generate,
                    icon: Icon(
                      Icons.refresh_rounded,
                      size: 20,
                      color: c.primary,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: c.border),
            Expanded(
              child: _loading
                  ? const ProjectListShimmer(itemCount: 3)
                  : ListView.separated(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.all(16),
                      itemCount: _tasks.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final t = _tasks[i];
                        final checked = _selected.contains(i);
                        return Material(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => setState(() {
                              checked ? _selected.remove(i) : _selected.add(i);
                            }),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: checked
                                      ? c.primary.withValues(alpha: 0.45)
                                      : c.border,
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Checkbox(
                                    value: checked,
                                    activeColor: c.primary,
                                    visualDensity: VisualDensity.compact,
                                    onChanged: (_) => setState(() {
                                      checked
                                          ? _selected.remove(i)
                                          : _selected.add(i);
                                    }),
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          t.title,
                                          style: AppStyles.body13Bold(context),
                                        ),
                                        if (t.description.isNotEmpty) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            t.description,
                                            style: AppStyles.body12Secondary(
                                              context,
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          children: [
                                            _Tag(label: t.priority.toUpperCase()),
                                            _Tag(label: t.track),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            if (!_loading && _tasks.isNotEmpty)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: AppPrimaryButton(
                      buttonText: 'Add ${_selected.length} Tasks to Board',
                      leadingIcon: Icons.add_task_rounded,
                      isDisabled: _selected.isEmpty,
                      onPressed: () => Navigator.of(context).pop([
                        for (final i in _selected) _tasks[i],
                      ]),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: c.backgroundPrimary,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: c.border),
      ),
      child: Text(label, style: AppStyles.caption10Bold(context)),
    );
  }
}
