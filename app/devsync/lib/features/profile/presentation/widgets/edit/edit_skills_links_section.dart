import 'package:devsync/core/shared/feedback/app_feedback.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/profile/data/utils/credential_validator.dart';
import 'package:devsync/features/profile/presentation/cubit/profile_controller.dart';
import 'package:devsync/features/profile/presentation/widgets/profile_field_decoration.dart';
import 'package:devsync/features/profile/presentation/widgets/profile_field_label.dart';
import 'package:devsync/features/profile/presentation/widgets/profile_section_label.dart';
import 'package:devsync/features/profile/presentation/widgets/profile_select_chip.dart';
import 'package:flutter/material.dart';

// Soft skills, project domains, and external links for Edit Profile.
class EditSkillsLinksSection extends StatelessWidget {
  const EditSkillsLinksSection({
    super.key,
    required this.profile,
    required this.portfolioController,
    required this.linkedinController,
  });

  final ProfileController profile;
  final TextEditingController portfolioController;
  final TextEditingController linkedinController;

  static const _softSkills = {
    'Adaptability': Icons.sync,
    'Communication': Icons.chat_bubble_outline,
    'Problem-solving': Icons.extension_outlined,
    'Leadership': Icons.emoji_objects_outlined,
    'Teamwork': Icons.groups_outlined,
    'Time Management': Icons.schedule,
  };

  static const _domains = {
    'Mobile Apps': Icons.smartphone,
    'Web Development': Icons.language,
    'AI/ML': Icons.auto_awesome,
    'UI/UX': Icons.draw_outlined,
    'Open Source': Icons.public,
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProfileSectionLabel(
          'Soft Skills',
          trailing:
              '${profile.softSkills.length} / ${ProfileController.maxSoftSkills}',
          icon: Icons.groups_outlined,
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in _softSkills.entries)
              ProfileSelectChip(
                e.key,
                icon: e.value,
                selected: profile.softSkills.contains(e.key),
                onTap: () {
                  if (!profile.toggleSoft(e.key)) {
                    AppFeedback.show(
                      context,
                      message: 'You can pick up to 4 core strengths.',
                      type: AppFeedbackType.warning,
                    );
                  }
                },
              ),
          ],
        ),
        const ProfileSectionLabel(
          'Project Domains & Interests',
          icon: Icons.interests_outlined,
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in _domains.entries)
              ProfileSelectChip(
                e.key,
                icon: e.value,
                selected: profile.domains.contains(e.key),
                onTap: () => profile.toggleDomain(e.key),
              ),
          ],
        ),
        const ProfileSectionLabel('Links', icon: Icons.link_rounded),
        _VerifiableLinkInput(
          label: 'Portfolio / Personal Website',
          trailing: 'Optional',
          controller: portfolioController,
          icon: Icons.public,
          hint: 'https://yourportfolio.dev',
          isLinkedIn: false,
          onChanged: (v) => profile.setLinks(portfolioUrl: v),
        ),
        const SizedBox(height: 14),
        _VerifiableLinkInput(
          label: 'LinkedIn Profile',
          trailing: 'Required',
          controller: linkedinController,
          icon: Icons.link,
          hint: 'https://linkedin.com/in/username',
          isLinkedIn: true,
          onChanged: (v) => profile.setLinks(linkedinUrl: v),
        ),
      ],
    );
  }
}

// URL field with one-tap live verification against spam or broken profile links.
class _VerifiableLinkInput extends StatefulWidget {
  const _VerifiableLinkInput({
    required this.label,
    required this.trailing,
    required this.controller,
    required this.icon,
    required this.hint,
    required this.isLinkedIn,
    required this.onChanged,
  });

  final String label;
  final String trailing;
  final TextEditingController controller;
  final IconData icon;
  final String hint;
  final bool isLinkedIn;
  final ValueChanged<String> onChanged;

  @override
  State<_VerifiableLinkInput> createState() => _VerifiableLinkInputState();
}

class _VerifiableLinkInputState extends State<_VerifiableLinkInput> {
  bool _checking = false;
  bool? _verified;

  Future<void> _verify() async {
    if (_checking) return;
    setState(() => _checking = true);
    final res = await CredentialValidator.verifyLinkReachable(
      widget.controller.text,
      isLinkedIn: widget.isLinkedIn,
    );
    if (!mounted) return;
    setState(() {
      _checking = false;
      _verified = res.isValid;
    });
    AppFeedback.show(
      context,
      message: res.isValid
          ? (res.message ?? 'Link verified!')
          : (res.message ?? 'Could not verify link.'),
      type: res.isValid ? AppFeedbackType.success : AppFeedbackType.warning,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProfileFieldLabel(widget.label, trailing: widget.trailing),
        TextField(
          controller: widget.controller,
          keyboardType: TextInputType.url,
          style: AppStyles.inputText(context),
          onChanged: (v) {
            if (_verified != null) setState(() => _verified = null);
            widget.onChanged(v);
          },
          decoration: profileFieldDecoration(
            context,
            prefixIcon: Icon(widget.icon, size: 18, color: c.textSecondary),
            hintText: widget.hint,
            suffixIcon: TextButton(
              onPressed: _checking ? null : _verify,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: Size.zero,
              ),
              child: _checking
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: c.primary,
                      ),
                    )
                  : _verified == true
                  ? Icon(Icons.verified_rounded, size: 18, color: c.success)
                  : Text(
                      'Verify',
                      style: AppStyles.body11Bold(context, color: c.primary),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
