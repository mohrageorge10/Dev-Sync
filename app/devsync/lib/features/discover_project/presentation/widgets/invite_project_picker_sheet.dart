import 'package:devsync/core/animations/app_shimmer.dart';
import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/routing/app_routes.dart';
import 'package:devsync/core/services/ai/n8n_ai_service.dart';
import 'package:devsync/core/shared/badges/app_badge.dart';
import 'package:devsync/core/shared/buttons/app_primary_button.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/discover_project/data/model/developer_model.dart';
import 'package:devsync/features/discover_project/data/model/project_model.dart';
import 'package:devsync/features/subscription/presentation/cubit/subscription_cubit.dart';
import 'package:flutter/material.dart';

// Bottom sheet allowing owners to pick an open role, evaluate a developer with AI, and invite them.
class InviteProjectPickerSheet extends StatefulWidget {
  const InviteProjectPickerSheet({
    super.key,
    required this.developer,
    required this.eligibleProjects,
    required this.hasAnyOwnedProjects,
    required this.onSelected,
  });

  final DeveloperModel developer;
  final List<ProjectModel> eligibleProjects;
  final bool hasAnyOwnedProjects;
  final void Function(ProjectModel project, String role) onSelected;

  static Future<void> show(
    BuildContext context, {
    required DeveloperModel developer,
    required List<ProjectModel> eligibleProjects,
    required bool hasAnyOwnedProjects,
    required void Function(ProjectModel project, String role) onSelected,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.backgroundPrimary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => InviteProjectPickerSheet(
        developer: developer,
        eligibleProjects: eligibleProjects,
        hasAnyOwnedProjects: hasAnyOwnedProjects,
        onSelected: (project, role) {
          Navigator.pop(sheetContext);
          onSelected(project, role);
        },
      ),
    );
  }

  @override
  State<InviteProjectPickerSheet> createState() =>
      _InviteProjectPickerSheetState();
}

class _InviteProjectPickerSheetState extends State<InviteProjectPickerSheet> {
  String? _analyzingProjectId;
  final Map<String, AiCandidateFit> _fits = {};
  final Map<String, String> _selectedRoles = {};

  static String _norm(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  List<String> _openRolesFor(ProjectModel project) {
    final raw = project.openTracks
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (raw.isNotEmpty) return raw;
    return [
      if (project.needs.trim().isNotEmpty)
        project.needs.trim()
      else
        'Contributor',
    ];
  }

  String _selectedRoleFor(ProjectModel project) {
    final saved = _selectedRoles[project.id];
    final roles = _openRolesFor(project);
    if (saved != null && roles.contains(saved)) return saved;
    final devRole = _norm(widget.developer.role);
    return roles.firstWhere(
      (r) => devRole.isNotEmpty && _norm(r) == devRole,
      orElse: () => roles.first,
    );
  }

  Future<void> _analyzeFit(ProjectModel project) async {
    if (_analyzingProjectId != null) return;
    if (ServiceLocator.isRegistered<SubscriptionCubit>()) {
      final allowed = await ServiceLocator.get<SubscriptionCubit>()
          .guardAiFeature(context, featureName: 'AI Candidate Fit');
      if (!allowed || !mounted) return;
    }
    setState(() => _analyzingProjectId = project.id);
    final d = widget.developer;
    final fit = await ServiceLocator.get<N8nAiService>().analyzeCandidateFit(
      developer: {
        'name': d.name,
        'role': d.role,
        'level': d.level,
        'bio': d.bio,
        'skills': d.skills,
        'country': d.country,
        'nativeLanguage': d.nativeLanguage,
        'repos': d.repositoriesCount,
        'commits': d.commitsCount,
      },
      project: {
        'title': project.title,
        'description': project.description,
        'tags': project.tags,
        'openTracks': project.openTracks,
        'needs': project.needs,
      },
    );
    if (!mounted) return;
    final roles = _openRolesFor(project);
    final recNorm = _norm(fit.recommendedRole);
    final matchedRole = roles.where((r) => recNorm.isNotEmpty && _norm(r) == recNorm);
    setState(() {
      _analyzingProjectId = null;
      _fits[project.id] = fit;
      if (matchedRole.isNotEmpty) {
        _selectedRoles[project.id] = matchedRole.first;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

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
            const SizedBox(height: 18),
            Text(
              'Invite ${widget.developer.name}',
              style: AppStyles.h3(context),
            ),
            const SizedBox(height: 4),
            Text(
              'Pick a project and open role, or run AI Fit to see their match score & best role.',
              style: AppStyles.body12Secondary(context),
            ),
            const SizedBox(height: 16),
            if (widget.eligibleProjects.isEmpty)
              _EmptyEligibleOwnedProjects(
                developer: widget.developer,
                hasAnyOwnedProjects: widget.hasAnyOwnedProjects,
              )
            else
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.58,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: widget.eligibleProjects.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final project = widget.eligibleProjects[i];
                    final openRoles = _openRolesFor(project);
                    final selectedRole = _selectedRoleFor(project);
                    return _OwnedProjectTile(
                      project: project,
                      openRoles: openRoles,
                      selectedRole: selectedRole,
                      onRoleSelected: (role) =>
                          setState(() => _selectedRoles[project.id] = role),
                      fit: _fits[project.id],
                      analyzing: _analyzingProjectId == project.id,
                      onAnalyze: () => _analyzeFit(project),
                      onInvite: () => widget.onSelected(project, selectedRole),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _OwnedProjectTile extends StatelessWidget {
  const _OwnedProjectTile({
    required this.project,
    required this.openRoles,
    required this.selectedRole,
    required this.onRoleSelected,
    required this.fit,
    required this.analyzing,
    required this.onAnalyze,
    required this.onInvite,
  });

  final ProjectModel project;
  final List<String> openRoles;
  final String selectedRole;
  final ValueChanged<String> onRoleSelected;
  final AiCandidateFit? fit;
  final bool analyzing;
  final VoidCallback onAnalyze;
  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: fit != null ? c.primary.withValues(alpha: 0.35) : c.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: c.subtleBlueSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(project.icon, color: c.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyles.title15Bold(context),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${project.members}/${project.maxMembers} members',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyles.body12Secondary(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: onInvite,
                borderRadius: BorderRadius.circular(10),
                child: AppBadge.info(context, 'Invite'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Select Open Role',
            style: AppStyles.body11Bold(context, color: c.textSecondary),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final role in openRoles)
                InkWell(
                  onTap: () => onRoleSelected(role),
                  borderRadius: BorderRadius.circular(10),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: selectedRole == role
                          ? c.subtleBlueSurface
                          : c.backgroundPrimary,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selectedRole == role ? c.primary : c.border,
                        width: selectedRole == role ? 1.3 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (selectedRole == role) ...[
                          Icon(
                            Icons.check_circle_rounded,
                            size: 13,
                            color: c.primary,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          role,
                          style: AppStyles.body11Bold(
                            context,
                            color: selectedRole == role
                                ? c.primary
                                : c.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (analyzing)
            const AppShimmer(
              child: AppShimmerBox(
                width: double.infinity,
                height: 54,
                radius: 10,
              ),
            )
          else if (fit != null)
            _CandidateFitCard(fit: fit!)
          else
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: onAnalyze,
                style: TextButton.styleFrom(
                  backgroundColor: c.subtleBlueSurface,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: Icon(
                  Icons.auto_awesome_rounded,
                  size: 14,
                  color: c.primary,
                ),
                label: Text(
                  'Analyze Fit with AI',
                  style: AppStyles.body11Bold(context, color: c.primary),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CandidateFitCard extends StatelessWidget {
  const _CandidateFitCard({required this.fit});

  final AiCandidateFit fit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: c.backgroundPrimary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: c.subtleBlueSurface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${fit.score}% Match',
                  style: AppStyles.body11Bold(context, color: c.primary),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Best Role: ${fit.recommendedRole}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyles.body12Bold(context),
                ),
              ),
              Text(
                fit.fromN8n ? 'n8n AI' : 'Smart',
                style: AppStyles.caption10Secondary(context),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(fit.summary, style: AppStyles.body12Secondary(context)),
          if (fit.strengths.isNotEmpty) ...[
            const SizedBox(height: 6),
            for (final s in fit.strengths)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '✓ $s',
                  style: AppStyles.body11Medium(context, color: c.success),
                ),
              ),
          ],
          if (fit.considerations.isNotEmpty) ...[
            const SizedBox(height: 4),
            for (final note in fit.considerations)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '• $note',
                  style: AppStyles.body11Secondary(context),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _EmptyEligibleOwnedProjects extends StatelessWidget {
  const _EmptyEligibleOwnedProjects({
    required this.developer,
    required this.hasAnyOwnedProjects,
  });

  final DeveloperModel developer;
  final bool hasAnyOwnedProjects;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          Icon(Icons.folder_off_outlined, size: 32, color: c.textSecondary),
          const SizedBox(height: 10),
          Text(
            hasAnyOwnedProjects
                ? 'No matching open projects'
                : "You don't own any open projects yet",
            textAlign: TextAlign.center,
            style: AppStyles.body14Bold(context),
          ),
          const SizedBox(height: 4),
          Text(
            hasAnyOwnedProjects
                ? 'None of your open projects currently need ${developer.role} or match ${developer.name}\'s skills.'
                : 'Create a project with an open slot for ${developer.role} or matching skills to invite ${developer.name}.',
            textAlign: TextAlign.center,
            style: AppStyles.body12Secondary(context),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: AppPrimaryButton(
              buttonText: 'Create Project',
              leadingIcon: Icons.add_rounded,
              isDisabled: false,
              onPressed: () {
                Navigator.pop(context);
                Navigator.of(context).pushNamed(AppRoutes.createProject);
              },
            ),
          ),
        ],
      ),
    );
  }
}
