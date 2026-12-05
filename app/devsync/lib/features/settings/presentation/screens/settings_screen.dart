import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/routing/app_routes.dart';
import 'package:devsync/core/shared/app_bar/custom_app_bar.dart';
import 'package:devsync/core/shared/feedback/app_feedback.dart';
import 'package:devsync/core/shared/glass/app_glass.dart';
import 'package:devsync/core/shared/tour/app_guided_tour.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/core/theme/theme_controller.dart';
import 'package:devsync/features/settings/data/models/user_settings.dart';
import 'package:devsync/features/settings/data/repositories/settings_repository.dart';
import 'package:devsync/features/settings/presentation/widgets/contact_support_sheet.dart';
import 'package:devsync/features/settings/presentation/widgets/settings_dialogs.dart';
import 'package:devsync/features/subscription/data/models/subscription_model.dart';
import 'package:devsync/features/subscription/presentation/cubit/subscription_cubit.dart';
import 'package:devsync/features/subscription/presentation/widgets/pro_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// Full App Settings screen (Appearance, Security, Privacy, Notifications, Legal & Account).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final SettingsRepository _repo;
  late final Stream<UserSettings> _settingsStream;

  @override
  void initState() {
    super.initState();
    _repo = ServiceLocator.get<SettingsRepository>();
    _settingsStream = _repo.watchSettings();
  }

  Future<void> _update(UserSettings next) async {
    try {
      await _repo.saveSettings(next);
    } catch (_) {
      if (mounted) {
        AppFeedback.show(
          context,
          message: 'Could not save setting. Please try again.',
          type: AppFeedbackType.error,
        );
      }
    }
  }

  Future<void> _sendResetEmail() async {
    try {
      await _repo.sendPasswordReset();
      if (mounted) {
        AppFeedback.show(
          context,
          message: 'Password reset link sent to ${_repo.userEmail}',
          type: AppFeedbackType.success,
        );
      }
    } catch (_) {
      if (mounted) {
        AppFeedback.show(
          context,
          message: 'Could not send reset email.',
          type: AppFeedbackType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: CustomAppBar(
        title: 'Settings',
        showActions: false,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: 20, color: c.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: GlassScaffoldBackground(
        child: SafeArea(
          bottom: false,
          child: StreamBuilder<UserSettings>(
            stream: _settingsStream,
            initialData: const UserSettings(),
            builder: (context, snapshot) {
              final s = snapshot.data ?? const UserSettings();

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                children: [
                  if (ServiceLocator.isRegistered<SubscriptionCubit>()) ...[
                    const _SettingsSectionHeader('SUBSCRIPTION & PLAN'),
                    GlassContainer(
                      borderRadius: 18,
                      child: BlocBuilder<SubscriptionCubit, SubscriptionModel>(
                        bloc: ServiceLocator.get<SubscriptionCubit>(),
                        builder: (ctx, sub) => ListTile(
                          leading: _SettingIcon(
                            icon: Icons.workspace_premium_rounded,
                            color: c.primary,
                          ),
                          title: Row(
                            children: [
                              Text(
                                sub.planLabel,
                                style: AppStyles.body14Bold(ctx),
                              ),
                              if (sub.isPro) ...[
                                const SizedBox(width: 6),
                                const ProBadge(),
                              ],
                            ],
                          ),
                          subtitle: Text(
                            sub.isPro
                                ? 'Unlimited AI, projects & priority discovery'
                                : '${sub.remainingAiCredits}/${SubscriptionModel.freeAiDailyLimit} free AI credits left today • Tap to upgrade',
                            style: AppStyles.body12Secondary(ctx),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: c.textSecondary,
                          ),
                          onTap: () => Navigator.of(
                            ctx,
                          ).pushNamed(AppRoutes.upgradePro),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                  const _SettingsSectionHeader('APPEARANCE'),
                  GlassContainer(
                    borderRadius: 18,
                    child: ValueListenableBuilder<ThemeMode>(
                      valueListenable: ThemeController.instance,
                      builder: (_, mode, _) {
                        final dark = mode == ThemeMode.dark;
                        return Column(
                          children: [
                            SwitchListTile.adaptive(
                              secondary: _SettingIcon(
                                icon: dark
                                    ? Icons.light_mode_rounded
                                    : Icons.dark_mode_outlined,
                                color: dark ? c.warning : c.primary,
                              ),
                              title: Text(
                                'Dark Mode',
                                style: AppStyles.body14Bold(context),
                              ),
                              subtitle: Text(
                                dark
                                    ? 'Liquid Glass Dark'
                                    : 'Liquid Glass Light',
                                style: AppStyles.body12Secondary(context),
                              ),
                              value: dark,
                              onChanged: (_) =>
                                  ThemeController.instance.toggle(),
                            ),
                            Divider(height: 1, color: c.border),
                            ListTile(
                              leading: _SettingIcon(
                                icon: Icons.tour_outlined,
                                color: c.primary,
                              ),
                              title: Text(
                                'App Guided Tour',
                                style: AppStyles.body14Bold(context),
                              ),
                              subtitle: Text(
                                'Replay the 5-step quick walkthrough',
                                style: AppStyles.body12Secondary(context),
                              ),
                              trailing: Icon(
                                Icons.chevron_right_rounded,
                                color: c.textSecondary,
                              ),
                              onTap: () {
                                Navigator.of(context).pop();
                                AppGuidedTour.replayTrigger.value++;
                              },
                            ),
                          ],
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 18),
                  const _SettingsSectionHeader('ACCOUNT & SECURITY'),
                  GlassContainer(
                    borderRadius: 18,
                    child: Column(
                      children: [
                        if (_repo.userEmail.isNotEmpty) ...[
                          ListTile(
                            leading: _SettingIcon(
                              icon: Icons.mail_outline_rounded,
                              color: c.primary,
                            ),
                            title: Text(
                              'Email Address',
                              style: AppStyles.body14Bold(context),
                            ),
                            subtitle: Text(
                              _repo.userEmail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppStyles.body12Secondary(context),
                            ),
                            trailing: _repo.isEmailVerified
                                ? Icon(
                                    Icons.verified_rounded,
                                    size: 18,
                                    color: c.success,
                                  )
                                : null,
                          ),
                          Divider(height: 1, color: c.border),
                        ],
                        if (_repo.hasPasswordProvider) ...[
                          ListTile(
                            leading: _SettingIcon(
                              icon: Icons.lock_outline_rounded,
                              color: c.primary,
                            ),
                            title: Text(
                              'Change Password',
                              style: AppStyles.body14Bold(context),
                            ),
                            subtitle: Text(
                              'Update your sign-in password',
                              style: AppStyles.body12Secondary(context),
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: c.textSecondary,
                            ),
                            onTap: () =>
                                showChangePasswordDialog(context, _repo),
                          ),
                          Divider(height: 1, color: c.border),
                        ],
                        ListTile(
                          leading: _SettingIcon(
                            icon: Icons.key_outlined,
                            color: c.warning,
                          ),
                          title: Text(
                            _repo.hasPasswordProvider
                                ? 'Reset Password via Email'
                                : 'Set a Password via Email',
                            style: AppStyles.body14Bold(context),
                          ),
                          subtitle: Text(
                            _repo.hasPasswordProvider
                                ? 'Receive a secure reset link'
                                : _repo.hasGoogleProvider
                                ? 'Signed in with Google? Tap to receive a link and create an email password.'
                                : 'Receive a secure link to create a password',
                            style: AppStyles.body12Secondary(context),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: c.textSecondary,
                          ),
                          onTap: _sendResetEmail,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),
                  const _SettingsSectionHeader('PRIVACY & VISIBILITY'),
                  GlassContainer(
                    borderRadius: 18,
                    child: Column(
                      children: [
                        SwitchListTile.adaptive(
                          secondary: _SettingIcon(
                            icon: Icons.circle_outlined,
                            color: c.success,
                          ),
                          title: Text(
                            'Show Online Status',
                            style: AppStyles.body14Bold(context),
                          ),
                          subtitle: Text(
                            'Let teammates see when you are active',
                            style: AppStyles.body12Secondary(context),
                          ),
                          value: s.showOnlineStatus,
                          onChanged: (v) =>
                              _update(s.copyWith(showOnlineStatus: v)),
                        ),
                        Divider(height: 1, color: c.border),
                        SwitchListTile.adaptive(
                          secondary: _SettingIcon(
                            icon: Icons.handshake_outlined,
                            color: c.primary,
                          ),
                          title: Text(
                            'Open to Collaborate',
                            style: AppStyles.body14Bold(context),
                          ),
                          subtitle: Text(
                            'Appear in recommended developers & invites',
                            style: AppStyles.body12Secondary(context),
                          ),
                          value: s.openToCollaborate,
                          onChanged: (v) =>
                              _update(s.copyWith(openToCollaborate: v)),
                        ),
                        Divider(height: 1, color: c.border),
                        SwitchListTile.adaptive(
                          secondary: _SettingIcon(
                            icon: Icons.chat_bubble_outline_rounded,
                            color: c.primary,
                          ),
                          title: Text(
                            'Allow Direct Messages',
                            style: AppStyles.body14Bold(context),
                          ),
                          subtitle: Text(
                            'Allow developers to message you 1-on-1',
                            style: AppStyles.body12Secondary(context),
                          ),
                          value: s.allowDirectMessages,
                          onChanged: (v) =>
                              _update(s.copyWith(allowDirectMessages: v)),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),
                  const _SettingsSectionHeader('NOTIFICATIONS'),
                  GlassContainer(
                    borderRadius: 18,
                    child: Column(
                      children: [
                        SwitchListTile.adaptive(
                          secondary: _SettingIcon(
                            icon: Icons.group_add_outlined,
                            color: c.primary,
                          ),
                          title: Text(
                            'Invitations & Join Requests',
                            style: AppStyles.body14Bold(context),
                          ),
                          value: s.notifyInvitations,
                          onChanged: (v) =>
                              _update(s.copyWith(notifyInvitations: v)),
                        ),
                        Divider(height: 1, color: c.border),
                        SwitchListTile.adaptive(
                          secondary: _SettingIcon(
                            icon: Icons.task_alt_rounded,
                            color: c.success,
                          ),
                          title: Text(
                            'Task Assignments & Reviews',
                            style: AppStyles.body14Bold(context),
                          ),
                          value: s.notifyTasks,
                          onChanged: (v) => _update(s.copyWith(notifyTasks: v)),
                        ),
                        Divider(height: 1, color: c.border),
                        SwitchListTile.adaptive(
                          secondary: _SettingIcon(
                            icon: Icons.alternate_email_rounded,
                            color: c.warning,
                          ),
                          title: Text(
                            'Chat & @Mentions',
                            style: AppStyles.body14Bold(context),
                          ),
                          value: s.notifyChatMentions,
                          onChanged: (v) =>
                              _update(s.copyWith(notifyChatMentions: v)),
                        ),
                        Divider(height: 1, color: c.border),
                        SwitchListTile.adaptive(
                          secondary: _SettingIcon(
                            icon: Icons.hub_outlined,
                            color: c.primary,
                          ),
                          title: Text(
                            'Track Community Activity',
                            style: AppStyles.body14Bold(context),
                          ),
                          value: s.notifyCommunity,
                          onChanged: (v) =>
                              _update(s.copyWith(notifyCommunity: v)),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),
                  const _SettingsSectionHeader('HELP & SUPPORT'),
                  GlassContainer(
                    borderRadius: 18,
                    child: Column(
                      children: [
                        ListTile(
                          leading: _SettingIcon(
                            icon: Icons.bug_report_outlined,
                            color: c.error,
                          ),
                          title: Text(
                            'Report a Problem',
                            style: AppStyles.body14Bold(context),
                          ),
                          subtitle: Text(
                            'Send bug details to ${ContactSupportSheet.supportEmail}',
                            style: AppStyles.body12Secondary(context),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: c.textSecondary,
                          ),
                          onTap: () => ContactSupportSheet.show(
                            context,
                            initialCategory: SupportCategory.bug,
                          ),
                        ),
                        Divider(height: 1, color: c.border),
                        ListTile(
                          leading: _SettingIcon(
                            icon: Icons.lightbulb_outline_rounded,
                            color: c.primary,
                          ),
                          title: Text(
                            'Send a Suggestion',
                            style: AppStyles.body14Bold(context),
                          ),
                          subtitle: Text(
                            'Share ideas & feedback with the DevSync team',
                            style: AppStyles.body12Secondary(context),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: c.textSecondary,
                          ),
                          onTap: () => ContactSupportSheet.show(
                            context,
                            initialCategory: SupportCategory.suggestion,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),
                  const _SettingsSectionHeader('LEGAL & ABOUT'),
                  GlassContainer(
                    borderRadius: 18,
                    child: Column(
                      children: [
                        ListTile(
                          leading: _SettingIcon(
                            icon: Icons.description_outlined,
                            color: c.textSecondary,
                          ),
                          title: Text(
                            'Terms of Service',
                            style: AppStyles.body14Bold(context),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: c.textSecondary,
                          ),
                          onTap: () => Navigator.of(
                            context,
                          ).pushNamed(AppRoutes.termsOfService),
                        ),
                        Divider(height: 1, color: c.border),
                        ListTile(
                          leading: _SettingIcon(
                            icon: Icons.privacy_tip_outlined,
                            color: c.textSecondary,
                          ),
                          title: Text(
                            'Privacy Policy',
                            style: AppStyles.body14Bold(context),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: c.textSecondary,
                          ),
                          onTap: () => Navigator.of(
                            context,
                          ).pushNamed(AppRoutes.privacyPolicy),
                        ),
                        Divider(height: 1, color: c.border),
                        ListTile(
                          leading: _SettingIcon(
                            icon: Icons.info_outline_rounded,
                            color: c.primary,
                          ),
                          title: Text(
                            'DevSync App',
                            style: AppStyles.body14Bold(context),
                          ),
                          trailing: Text(
                            'v1.0.0',
                            style: AppStyles.body12Secondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),
                  const _SettingsSectionHeader('DANGER ZONE'),
                  GlassContainer(
                    borderRadius: 18,
                    borderColor: c.error.withValues(alpha: 0.3),
                    child: ListTile(
                      leading: _SettingIcon(
                        icon: Icons.delete_forever_outlined,
                        color: c.error,
                      ),
                      title: Text(
                        'Delete Account',
                        style: AppStyles.body14Bold(context, color: c.error),
                      ),
                      subtitle: Text(
                        'Permanently delete your account and data',
                        style: AppStyles.body12Secondary(context),
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: c.error,
                      ),
                      onTap: () => showDeleteAccountDialog(context, _repo),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SettingsSectionHeader extends StatelessWidget {
  const _SettingsSectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: AppStyles.body11Bold(
          context,
          color: c.textSecondary,
        ).copyWith(letterSpacing: 0.8),
      ),
    );
  }
}

class _SettingIcon extends StatelessWidget {
  const _SettingIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 19, color: color),
    );
  }
}
