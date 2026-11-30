import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/services/ai/n8n_ai_service.dart';
import 'package:devsync/core/shared/app_bar/custom_app_bar.dart';
import 'package:devsync/core/shared/feedback/app_feedback.dart';
import 'package:devsync/core/shared/input_fields/app_input_field.dart';
import 'package:devsync/core/shared/selectors/app_dropdown_field.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/models/developer_model.dart';
import '../../data/models/project_model.dart';
import '../cubit/my_projects_cubit.dart';
import '../widgets/app_button.dart';
import '../widgets/invite_developer_screen/ai_candidate_fit_card.dart';
import '../widgets/invite_developer_screen/developer_card.dart';
import '../widgets/section_card.dart';
import '../widgets/section_title.dart';

// Screen for inviting a developer to an owned project with AI candidate fit analysis.
class InviteDeveloperScreen extends StatefulWidget {
  const InviteDeveloperScreen({super.key, required this.developer});

  final DeveloperModel developer;

  @override
  State<InviteDeveloperScreen> createState() => _InviteDeveloperScreenState();
}

class _InviteDeveloperScreenState extends State<InviteDeveloperScreen> {
  final _messageController = TextEditingController();
  final Map<String, AiCandidateFit> _fitCache = {};
  Map<String, dynamic> _userProfile = const {};
  List<ProjectModel> _myProjects = [];
  ProjectModel? _selectedProject;
  String? _selectedRole;
  bool _analyzingFit = false;
  bool _draftingMessage = false;

  @override
  void initState() {
    super.initState();
    final state = context.read<MyProjectsCubit>().state;
    if (state is MyProjectsLoaded) {
      _myProjects = state.ongoing
          .where((p) => p.isOwner && p.openRoles.isNotEmpty)
          .toList();
    }
    if (_myProjects.isNotEmpty) {
      _selectedProject = _myProjects.first;
      _selectedRole = _selectedProject!.openRoles.first;
    }
    _loadProfileAndAnalyze();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadProfileAndAnalyze() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.developer.id)
          .get();
      if (doc.exists && doc.data() != null && mounted) {
        setState(() => _userProfile = doc.data()!);
      }
    } catch (_) {}

    if (_selectedProject != null && mounted) {
      await _analyzeSelectedProject();
    }
  }

  Future<void> _analyzeSelectedProject({bool force = false}) async {
    final project = _selectedProject;
    if (project == null) return;
    if (!force && _fitCache.containsKey(project.id)) {
      _applyRecommendedRoleIfMatching(_fitCache[project.id]!);
      return;
    }

    setState(() => _analyzingFit = true);
    final d = widget.developer;
    final profileSkills = _userProfile['skills'] is Iterable
        ? (_userProfile['skills'] as Iterable)
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList()
        : <String>[];

    final fit = await ServiceLocator.get<N8nAiService>().analyzeCandidateFit(
      developer: {
        'name': d.name,
        'role': (_userProfile['track'] ?? d.title).toString(),
        'level': (_userProfile['experienceLevel'] ?? '').toString(),
        'bio': (_userProfile['bio'] ?? '').toString(),
        'skills': profileSkills.isNotEmpty ? profileSkills : d.skills,
        'country': (_userProfile['country'] ?? '').toString(),
        'nativeLanguage': (_userProfile['nativeLanguage'] ?? '').toString(),
      },
      project: {
        'title': project.name,
        'description': project.description,
        'tags': project.tags,
        'openTracks': project.openRoles.map(_formatRole).toList(),
        'needs': project.openRoles.map(_formatRole).join(', '),
      },
    );

    if (!mounted) return;
    setState(() {
      _analyzingFit = false;
      _fitCache[project.id] = fit;
    });
    _applyRecommendedRoleIfMatching(fit);
  }

  String? _matchingOpenRole(String recommended) {
    final project = _selectedProject;
    if (project == null) return null;
    final normRec = _normalize(recommended);
    for (final role in project.openRoles) {
      final normRole = _normalize(role);
      final normFormatted = _normalize(_formatRole(role));
      if (normRole == normRec ||
          normFormatted == normRec ||
          normRec.contains(normRole) ||
          normRole.contains(normRec)) {
        return role;
      }
    }
    return null;
  }

  void _applyRecommendedRoleIfMatching(AiCandidateFit fit) {
    final matched = _matchingOpenRole(fit.recommendedRole);
    if (matched != null && mounted) {
      setState(() => _selectedRole = matched);
    }
  }

  Future<void> _draftMessageWithAi() async {
    final project = _selectedProject;
    if (project == null || _draftingMessage) return;
    setState(() => _draftingMessage = true);

    final fit = _fitCache[project.id];
    final roleLabel = _formatRole(_selectedRole ?? project.openRoles.first);
    final firstName = widget.developer.name.trim().split(' ').first;
    final topSkill = widget.developer.skills.take(2).join(' & ');

    final draft = fit != null && fit.strengths.isNotEmpty
        ? 'Hi $firstName! We\'re building ${project.name} and would love to have you join as our $roleLabel contributor. ${fit.strengths.first}, and we think you\'d make a great impact on the team!'
        : 'Hi $firstName! We\'re building ${project.name} and your background in ${topSkill.isNotEmpty ? topSkill : roleLabel} stood out to us. Would you like to join our team in the $roleLabel role?';

    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;
    setState(() {
      _messageController.text = draft;
      _draftingMessage = false;
    });
  }

  void _send() {
    if (_selectedProject == null || _selectedRole == null) {
      AppFeedback.show(
        context,
        message: 'Please select a project and a role.',
        type: AppFeedbackType.error,
      );
      return;
    }
    if (_messageController.text.trim().isEmpty) {
      AppFeedback.show(
        context,
        message: 'Please write a short message.',
        type: AppFeedbackType.error,
      );
      return;
    }
    context.read<MyProjectsCubit>().sendInvitation(
      project: _selectedProject!,
      developer: widget.developer,
      role: _selectedRole!,
      message: _messageController.text.trim(),
    );
    Navigator.pop(context);
  }

  String _normalize(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  String _formatRole(String raw) {
    final key = _normalize(raw);
    return switch (key) {
      'uiux' || 'uxui' || 'design' => 'UI/UX',
      'aiml' || 'ai' || 'ml' => 'AI & ML',
      'qa' || 'testing' => 'QA',
      'devops' => 'DevOps',
      'fullstack' => 'Full Stack',
      'frontend' => 'Frontend',
      'backend' => 'Backend',
      'mobile' => 'Mobile',
      'cybersecurity' || 'security' => 'Security',
      'data' || 'datascience' => 'Data',
      _ => raw.isEmpty
          ? raw
          : raw[0].toUpperCase() + raw.substring(1).toLowerCase(),
    };
  }

  String _buildSubtitle() {
    final parts = <String>[
      widget.developer.title,
      if ((_userProfile['experienceLevel'] ?? '').toString().trim().isNotEmpty)
        _userProfile['experienceLevel'].toString().trim(),
      if ((_userProfile['country'] ?? '').toString().trim().isNotEmpty)
        _userProfile['country'].toString().trim(),
    ];
    return parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final currentFit = _selectedProject != null
        ? _fitCache[_selectedProject!.id]
        : null;
    final recommendedOpenRole = currentFit != null
        ? _matchingOpenRole(currentFit.recommendedRole)
        : null;

    return Scaffold(
      backgroundColor: c.surface,
      appBar: CustomAppBar(
        title: 'Invite Developer',
        showActions: false,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: 20, color: c.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          DeveloperCard(
            developer: widget.developer,
            photoUrl: (_userProfile['photoUrl'] ?? '').toString().trim(),
            subtitle: _buildSubtitle(),
            aiFitScore: currentFit?.score,
          ),
          if (_selectedProject != null)
            AiCandidateFitCard(
              fit: currentFit,
              isLoading: _analyzingFit,
              onRefresh: () => _analyzeSelectedProject(force: true),
              isRecommendedRoleSelected:
                  recommendedOpenRole != null &&
                  _selectedRole == recommendedOpenRole,
              onApplyRecommendedRole: recommendedOpenRole != null
                  ? () => setState(() => _selectedRole = recommendedOpenRole)
                  : null,
            ),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppDropdownField<ProjectModel>(
                  label: 'Select Project',
                  hint: 'Choose an active project',
                  value: _selectedProject,
                  items: _myProjects,
                  itemLabel: (p) => p.name,
                  onChanged: (project) {
                    setState(() {
                      _selectedProject = project;
                      _selectedRole = project?.openRoles.firstOrNull;
                    });
                    if (project != null) _analyzeSelectedProject();
                  },
                ),
                const SizedBox(height: 18),
                const SectionTitle('Offered Role'),
                if (_selectedProject != null)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final role in _selectedProject!.openRoles)
                        _RoleOptionPill(
                          label: _formatRole(role),
                          selected: _selectedRole == role,
                          isAiPick: recommendedOpenRole == role,
                          onTap: () => setState(() => _selectedRole = role),
                        ),
                    ],
                  ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Personal Message',
                        style: AppStyles.body14Bold(context),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _draftingMessage ? null : _draftMessageWithAi,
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
                        size: 13,
                        color: c.primary,
                      ),
                      label: Text(
                        'Draft with AI',
                        style: AppStyles.body11Bold(context, color: c.primary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                AppInputField(
                  controller: _messageController,
                  hint: 'Tell them why you want them on your team...',
                  maxLines: 4,
                  inputFormatters: [LengthLimitingTextInputFormatter(500)],
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          AppButton(label: 'Send Invitation', onPressed: _send),
        ],
      ),
    );
  }
}

class _RoleOptionPill extends StatelessWidget {
  const _RoleOptionPill({
    required this.label,
    required this.selected,
    required this.isAiPick,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool isAiPick;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? c.subtleBlueSurface : c.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? c.primary : c.border,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              Icon(Icons.check_circle_rounded, size: 15, color: c.primary),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: AppStyles.body12SemiBold(
                context,
                color: selected ? c.primary : c.textPrimary,
              ),
            ),
            if (isAiPick) ...[
              const SizedBox(width: 5),
              Icon(
                Icons.auto_awesome_rounded,
                size: 13,
                color: c.primary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
