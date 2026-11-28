import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/routing/app_routes.dart';
import 'package:devsync/core/services/firebase/presence_service.dart';
import 'package:devsync/core/shared/feedback/app_feedback.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/discover_project/presentation/cubit/discover/discover_cubit.dart';
import 'package:devsync/features/my_projects/presentation/cubit/my_projects_cubit.dart';
import 'package:devsync/features/my_teams/data/app_state.dart';
import 'package:devsync/features/settings/data/repositories/settings_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// Dialog to update the user's email/password login credentials.
Future<void> showChangePasswordDialog(
  BuildContext context,
  SettingsRepository repo,
) async {
  final c = context.colors;
  final currentCtrl = TextEditingController();
  final newCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();
  bool submitting = false;
  String? errorText;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        backgroundColor: c.backgroundPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Change Password', style: AppStyles.title17Bold(ctx)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _PasswordField(
                controller: currentCtrl,
                label: 'Current password',
              ),
              const SizedBox(height: 10),
              _PasswordField(
                controller: newCtrl,
                label: 'New password (min 6 chars)',
              ),
              const SizedBox(height: 10),
              _PasswordField(
                controller: confirmCtrl,
                label: 'Confirm new password',
              ),
              if (errorText != null) ...[
                const SizedBox(height: 10),
                Text(
                  errorText!,
                  style: AppStyles.body12Primary(ctx).copyWith(color: c.error),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: submitting ? null : () => Navigator.pop(ctx),
            child: Text('Cancel', style: AppStyles.body14Secondary(ctx)),
          ),
          TextButton(
            onPressed: submitting
                ? null
                : () async {
                    final cur = currentCtrl.text;
                    final next = newCtrl.text;
                    final conf = confirmCtrl.text;
                    if (cur.isEmpty || next.length < 6) {
                      setState(
                        () => errorText =
                            'Enter current password and a new password (6+ chars).',
                      );
                      return;
                    }
                    if (next != conf) {
                      setState(() => errorText = 'New passwords do not match.');
                      return;
                    }
                    setState(() {
                      submitting = true;
                      errorText = null;
                    });
                    try {
                      await repo.changePassword(
                        currentPassword: cur,
                        newPassword: next,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) {
                        AppFeedback.show(
                          context,
                          message: 'Password updated successfully.',
                          type: AppFeedbackType.success,
                        );
                      }
                    } on FirebaseAuthException catch (e) {
                      setState(() {
                        submitting = false;
                        errorText = _friendlyAuthError(e);
                      });
                    } catch (_) {
                      setState(() {
                        submitting = false;
                        errorText = 'Could not update password. Try again.';
                      });
                    }
                  },
            child: submitting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    'Update',
                    style: AppStyles.body14Bold(ctx, color: c.primary),
                  ),
          ),
        ],
      ),
    ),
  );

  currentCtrl.dispose();
  newCtrl.dispose();
  confirmCtrl.dispose();
}

// Destructive confirmation dialog for permanent account deletion.
Future<void> showDeleteAccountDialog(
  BuildContext context,
  SettingsRepository repo,
) async {
  final c = context.colors;
  final passwordCtrl = TextEditingController();
  final needsPassword = repo.hasPasswordProvider;
  bool submitting = false;
  String? errorText;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        backgroundColor: c.backgroundPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: c.error, size: 22),
            const SizedBox(width: 8),
            Text('Delete Account?', style: AppStyles.title17Bold(ctx)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This permanently removes your DevSync profile and sign-in access. This action cannot be undone.',
              style: AppStyles.body13Secondary(ctx),
            ),
            if (needsPassword) ...[
              const SizedBox(height: 12),
              _PasswordField(
                controller: passwordCtrl,
                label: 'Confirm your password',
              ),
            ],
            if (errorText != null) ...[
              const SizedBox(height: 10),
              Text(
                errorText!,
                style: AppStyles.body12Primary(ctx).copyWith(color: c.error),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: submitting ? null : () => Navigator.pop(ctx),
            child: Text('Cancel', style: AppStyles.body14Secondary(ctx)),
          ),
          TextButton(
            onPressed: submitting
                ? null
                : () async {
                    if (needsPassword && passwordCtrl.text.isEmpty) {
                      setState(
                        () => errorText = 'Please enter your password first.',
                      );
                      return;
                    }
                    setState(() {
                      submitting = true;
                      errorText = null;
                    });
                    try {
                      if (ServiceLocator.isRegistered<PresenceService>()) {
                        await ServiceLocator.get<PresenceService>().goOffline();
                      }
                      await repo.deleteAccount(
                        currentPassword:
                            needsPassword ? passwordCtrl.text : null,
                      );
                      if (ServiceLocator.isRegistered<DiscoverCubit>()) {
                        ServiceLocator.get<DiscoverCubit>().reset();
                      }
                      if (ServiceLocator.isRegistered<TeamsController>()) {
                        ServiceLocator.get<TeamsController>().reset();
                      }
                      if (ServiceLocator.isRegistered<MyProjectsCubit>()) {
                        ServiceLocator.get<MyProjectsCubit>().reset();
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) {
                        Navigator.of(context).pushNamedAndRemoveUntil(
                          AppRoutes.authEntry,
                          (_) => false,
                        );
                      }
                    } on FirebaseAuthException catch (e) {
                      setState(() {
                        submitting = false;
                        errorText = e.code == 'requires-recent-login'
                            ? 'Please sign out and sign in again before deleting your account.'
                            : (e.message ?? 'Could not delete account.');
                      });
                    } catch (_) {
                      setState(() {
                        submitting = false;
                        errorText = 'Could not delete account. Try again.';
                      });
                    }
                  },
            child: submitting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    'Delete',
                    style: AppStyles.body14Bold(ctx, color: c.error),
                  ),
          ),
        ],
      ),
    ),
  );

  passwordCtrl.dispose();
}

String _friendlyAuthError(FirebaseAuthException e) {
  return switch (e.code) {
    'wrong-password' ||
    'invalid-credential' ||
    'invalid-login-credentials' => 'Current password is incorrect.',
    'unknown-error' || 'internal-error' =>
      'Current password may be incorrect or blocked on this platform. Double-check it or use "Reset Password via Email".',
    'weak-password' =>
      'New password is too weak. Use at least 8 characters with letters & numbers.',
    'too-many-requests' => 'Too many attempts. Please wait a moment and retry.',
    'requires-recent-login' =>
      'Please sign out and sign in again to change your password.',
    _ => '${e.message ?? 'Could not update password.'} (${e.code})',
  };
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({required this.controller, required this.label});

  final TextEditingController controller;
  final String label;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return TextField(
      controller: widget.controller,
      obscureText: _obscure,
      style: AppStyles.body14Primary(context),
      decoration: InputDecoration(
        labelText: widget.label,
        labelStyle: AppStyles.body12Secondary(context),
        filled: true,
        fillColor: c.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.border),
        ),
        suffixIcon: IconButton(
          icon: Icon(
            _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            size: 18,
            color: c.textSecondary,
          ),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
    );
  }
}
