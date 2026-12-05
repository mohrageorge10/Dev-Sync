import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/services/firebase/firebase_auth_service.dart';
import 'package:devsync/core/services/firebase/firebase_constants.dart';
import 'package:devsync/core/services/firebase/firestore_service.dart';
import 'package:devsync/core/shared/buttons/app_primary_button.dart';
import 'package:devsync/core/shared/feedback/app_feedback.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/profile/presentation/cubit/profile_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

// Support inquiry category for contacting the DevSync team.
enum SupportCategory { bug, suggestion, general }

extension SupportCategoryX on SupportCategory {
  String get label => switch (this) {
    SupportCategory.bug => 'Bug Report',
    SupportCategory.suggestion => 'Suggestion',
    SupportCategory.general => 'General',
  };

  IconData get icon => switch (this) {
    SupportCategory.bug => Icons.bug_report_outlined,
    SupportCategory.suggestion => Icons.lightbulb_outline_rounded,
    SupportCategory.general => Icons.help_outline_rounded,
  };

  String get subjectHint => switch (this) {
    SupportCategory.bug => 'e.g. Issue sending an invitation...',
    SupportCategory.suggestion => 'e.g. Add Kanban view for team tasks...',
    SupportCategory.general => 'e.g. Question about my account...',
  };

  String get messageHint => switch (this) {
    SupportCategory.bug =>
      'Describe what happened, the screen you were on, and steps to reproduce...',
    SupportCategory.suggestion =>
      'Share your idea and how it would improve DevSync...',
    SupportCategory.general => 'Write your message to the DevSync team...',
  };
}

// Bottom sheet allowing users to report bugs or send suggestions to devsync50@gmail.com.
class ContactSupportSheet extends StatefulWidget {
  const ContactSupportSheet({
    super.key,
    this.initialCategory = SupportCategory.bug,
  });

  static const String supportEmail = 'devsync50@gmail.com';
  final SupportCategory initialCategory;

  static Future<void> show(
    BuildContext context, {
    SupportCategory initialCategory = SupportCategory.bug,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ContactSupportSheet(initialCategory: initialCategory),
    );
  }

  @override
  State<ContactSupportSheet> createState() => _ContactSupportSheetState();
}

class _ContactSupportSheetState extends State<ContactSupportSheet> {
  late SupportCategory _category = widget.initialCategory;
  final TextEditingController _subjectCtrl = TextEditingController();
  final TextEditingController _messageCtrl = TextEditingController();
  bool _sending = false;
  bool _copied = false;
  String? _errorText;

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  String _platformLabel() {
    if (kIsWeb) return 'Web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'Android',
      TargetPlatform.iOS => 'iOS',
      TargetPlatform.windows => 'Windows',
      TargetPlatform.macOS => 'macOS',
      TargetPlatform.linux => 'Linux',
      TargetPlatform.fuchsia => 'Fuchsia',
    };
  }

  // Format a clean, minimal email body that reads naturally in Gmail and mobile mail apps.
  String _buildEmailBody({
    required String message,
    required String userName,
    required String username,
  }) {
    final handle = username.isNotEmpty
        ? ' (@${username.replaceAll('@', '')})'
        : '';

    return [
      'Hi DevSync Team,',
      '',
      message,
      '',
      '—',
      '$userName$handle',
      'Category: ${_category.label}',
      'Platform: ${_platformLabel()} • DevSync v1.0.0',
    ].join('\n');
  }

  Future<void> _copySupportEmail() async {
    await Clipboard.setData(
      const ClipboardData(text: ContactSupportSheet.supportEmail),
    );
    if (!mounted) return;
    setState(() => _copied = true);
    AppFeedback.show(
      context,
      message: 'Copied ${ContactSupportSheet.supportEmail} to clipboard.',
      type: AppFeedbackType.success,
      fromTop: true,
    );
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  Future<void> _submit() async {
    final message = _messageCtrl.text.trim();
    if (message.isEmpty) {
      setState(() => _errorText = 'Please write your message first.');
      AppFeedback.show(
        context,
        message: 'Please write your message first.',
        type: AppFeedbackType.info,
        fromTop: true,
      );
      return;
    }
    if (_errorText != null) setState(() => _errorText = null);

    setState(() => _sending = true);

    final auth = ServiceLocator.isRegistered<FirebaseAuthService>()
        ? ServiceLocator.get<FirebaseAuthService>()
        : null;
    final profile = ServiceLocator.isRegistered<ProfileController>()
        ? ServiceLocator.get<ProfileController>()
        : null;

    final uid = auth?.currentUserId ?? '';
    final userEmail = auth?.currentUser?.email ?? '';
    final userName = (profile?.displayName.trim().isNotEmpty ?? false)
        ? profile!.displayName.trim()
        : (auth?.currentUser?.displayName ?? 'DevSync User');
    final username = profile?.username.trim() ?? '';
    final rawSubject = _subjectCtrl.text.trim();
    final displaySubject = rawSubject.isNotEmpty
        ? rawSubject
        : '${_category.label} from $userName';
    final emailSubject = '[DevSync - ${_category.label}] $displaySubject';
    final emailBody = _buildEmailBody(
      message: message,
      userName: userName,
      username: username,
    );

    // Log a copy in Firestore feedback collection so no report is lost.
    if (ServiceLocator.isRegistered<FirestoreService>()) {
      try {
        final fs = ServiceLocator.get<FirestoreService>();
        await fs.addDocument(
          collectionPath: FirebaseConstants.feedbackCollection,
          data: {
            FirebaseConstants.fieldUid: uid,
            FirebaseConstants.fieldKind: 'support_${_category.name}',
            'category': _category.label,
            'subject': displaySubject,
            'message': message,
            'senderName': userName,
            'senderEmail': userEmail,
            'platform': _platformLabel(),
            'toEmail': ContactSupportSheet.supportEmail,
            FirebaseConstants.fieldCreatedAt: fs.serverTimestamp,
          },
        );
      } catch (_) {}
    }

    // Build mailto URI with %20 spaces for universal Gmail / Outlook / Apple Mail compatibility.
    final mailtoUri = Uri.parse(
      'mailto:${ContactSupportSheet.supportEmail}'
      '?subject=${Uri.encodeComponent(emailSubject)}'
      '&body=${Uri.encodeComponent(emailBody)}',
    );

    var launched = false;
    try {
      launched = await launchUrl(
        mailtoUri,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {}

    if (!mounted) return;
    setState(() => _sending = false);

    if (launched) {
      Navigator.of(context).pop();
      AppFeedback.show(
        context,
        title: 'Email draft ready',
        message: 'Opening your mail app to send to ${ContactSupportSheet.supportEmail}.',
        type: AppFeedbackType.success,
      );
    } else {
      await Clipboard.setData(
        ClipboardData(
          text: 'To: ${ContactSupportSheet.supportEmail}\n'
              'Subject: $emailSubject\n\n$emailBody',
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      AppFeedback.show(
        context,
        title: 'Feedback saved & copied',
        message:
            'No email app found. Your message was saved and copied — send it to ${ContactSupportSheet.supportEmail}.',
        type: AppFeedbackType.info,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
        decoration: BoxDecoration(
          color: c.backgroundPrimary,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: c.border),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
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
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: c.subtleBlueSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.support_agent_rounded,
                        color: c.primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Contact DevSync Team',
                            style: AppStyles.title16Bold(context),
                          ),
                          Text(
                            'Report an issue or share a suggestion with us',
                            style: AppStyles.body12Secondary(context),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Support email chip with 1-tap copy and instant inline confirmation.
                Material(
                  color: _copied ? c.subtle(c.success) : c.surface,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: _copySupportEmail,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _copied ? c.success : c.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _copied
                                ? Icons.check_circle_rounded
                                : Icons.mail_outline_rounded,
                            size: 16,
                            color: _copied ? c.success : c.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              ContactSupportSheet.supportEmail,
                              style: AppStyles.body12Bold(
                                context,
                                color: _copied ? c.success : c.primary,
                              ),
                            ),
                          ),
                          if (_copied)
                            Text(
                              'Copied!',
                              style: AppStyles.body11Bold(
                                context,
                                color: c.success,
                              ),
                            )
                          else
                            Icon(
                              Icons.copy_rounded,
                              size: 16,
                              color: c.textSecondary,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text('Type', style: AppStyles.body12Bold(context)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final cat in SupportCategory.values)
                      InkWell(
                        onTap: () => setState(() => _category = cat),
                        borderRadius: BorderRadius.circular(12),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _category == cat
                                ? c.subtleBlueSurface
                                : c.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _category == cat ? c.primary : c.border,
                              width: _category == cat ? 1.4 : 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                cat.icon,
                                size: 15,
                                color: _category == cat
                                    ? c.primary
                                    : c.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                cat.label,
                                style: AppStyles.body12SemiBold(
                                  context,
                                  color: _category == cat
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
                const SizedBox(height: 14),
                Text('Subject (optional)', style: AppStyles.body12Bold(context)),
                const SizedBox(height: 6),
                TextField(
                  controller: _subjectCtrl,
                  maxLength: 80,
                  style: AppStyles.body13Primary(context),
                  decoration: InputDecoration(
                    hintText: _category.subjectHint,
                    hintStyle: AppStyles.body12Secondary(context),
                    counterText: '',
                    filled: true,
                    fillColor: c.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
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
                Text('Details', style: AppStyles.body12Bold(context)),
                const SizedBox(height: 6),
                TextField(
                  controller: _messageCtrl,
                  minLines: 4,
                  maxLines: 6,
                  maxLength: 1000,
                  onChanged: (_) {
                    if (_errorText != null) setState(() => _errorText = null);
                  },
                  style: AppStyles.body13Primary(context),
                  decoration: InputDecoration(
                    hintText: _category.messageHint,
                    hintStyle: AppStyles.body12Secondary(context),
                    errorText: _errorText,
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
                    buttonText: _sending ? 'Preparing email...' : 'Send Email to DevSync',
                    trailingIcon: Icons.send_rounded,
                    isDisabled: _sending,
                    onPressed: _submit,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
