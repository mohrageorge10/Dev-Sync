import 'package:devsync/core/shared/app_bar/custom_app_bar.dart';
import 'package:devsync/core/shared/glass/app_glass.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:flutter/material.dart';

// Legal document type displayed on LegalDocumentScreen.
enum LegalDocType { terms, privacy }

// Liquid Glass screen displaying DevSync Terms of Service or Privacy Policy.
class LegalDocumentScreen extends StatelessWidget {
  const LegalDocumentScreen({super.key, required this.type});

  final LegalDocType type;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isTerms = type == LegalDocType.terms;
    final sections = isTerms ? _termsSections : _privacySections;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: CustomAppBar(
        title: isTerms ? 'Terms of Service' : 'Privacy Policy',
        showActions: false,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: 20, color: c.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: GlassScaffoldBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
            children: [
              // Hero summary header card.
              GlassContainer(
                borderRadius: 20,
                padding: const EdgeInsets.all(18),
                borderColor: c.primary.withValues(alpha: 0.22),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: c.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        isTerms
                            ? Icons.gavel_rounded
                            : Icons.verified_user_outlined,
                        color: c.primary,
                        size: 23,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isTerms
                                ? 'DevSync Terms of Service'
                                : 'DevSync Privacy Policy',
                            style: AppStyles.title16Bold(context),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: c.subtleBlueSurface,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Last updated • November 2026',
                              style: AppStyles.body11Bold(
                                context,
                                color: c.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < sections.length; i++) ...[
                _LegalSectionCard(
                  number: '0${i + 1}',
                  title: sections[i].title,
                  body: sections[i].body,
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LegalSectionCard extends StatelessWidget {
  const _LegalSectionCard({
    required this.number,
    required this.title,
    required this.body,
  });

  final String number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GlassContainer(
      borderRadius: 18,
      padding: const EdgeInsets.all(16),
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
                  number,
                  style: AppStyles.body11Bold(context, color: c.primary),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(title, style: AppStyles.title15Bold(context)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            body,
            style: AppStyles.body13Secondary(context).copyWith(height: 1.55),
          ),
        ],
      ),
    );
  }
}

const _termsSections = [
  (
    title: 'Acceptance of Terms',
    body:
        'By creating a DevSync account or browsing projects as a guest, you agree to follow these Terms of Service and our community guidelines.',
  ),
  (
    title: 'Accounts & Eligibility',
    body:
        'You are responsible for keeping your login credentials secure and ensuring that your profile skills, track, and portfolio details remain accurate.',
  ),
  (
    title: 'Project Collaboration',
    body:
        'Project owners and contributors agree to collaborate respectfully, honor agreed milestones, and respect open-source licenses and intellectual property rights.',
  ),
  (
    title: 'Acceptable Use',
    body:
        'Spam, harassment, impersonation, or uploading malicious repositories and links is strictly prohibited and may result in account suspension.',
  ),
  (
    title: 'Updates to Terms',
    body:
        'We may update these terms as DevSync evolves. Continued use of the platform after updates means you accept the revised terms.',
  ),
];

const _privacySections = [
  (
    title: 'Information We Collect',
    body:
        'We collect your name, email address, public profile details (skills, track, bio, portfolio links), and project activity to power collaboration and matching.',
  ),
  (
    title: 'How We Use Your Data',
    body:
        'Your data is used to authenticate your account, match you with open projects and developers, manage team invitations, and improve platform reliability.',
  ),
  (
    title: 'Public vs. Private Information',
    body:
        'Your public profile (name, @handle, track, skills, and bio) is visible to other developers. Your email address and private account settings remain private.',
  ),
  (
    title: 'Data Storage & Security',
    body:
        'Account data is stored securely using Firebase Authentication and Cloud Firestore with strict access rules protecting private records.',
  ),
  (
    title: 'Your Controls',
    body:
        'You can update your profile, disconnect external accounts, or delete your account and associated data at any time from Settings.',
  ),
];
