import 'package:devsync/core/routing/app_routes.dart';
import 'package:devsync/core/shared/glass/app_glass.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/notifications/data/models/app_notification.dart';
import 'package:flutter/material.dart';

// Swipe-to-dismiss glass notification card.
class NotificationTile extends StatelessWidget {
  const NotificationTile({
    super.key,
    required this.item,
    required this.onTap,
    required this.onDismiss,
  });

  final AppNotification item;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}';
  }

  Color _accentFor(AppNotificationType type, AppColors c) => switch (type) {
    AppNotificationType.invitation ||
    AppNotificationType.joinRequest => c.primary,
    AppNotificationType.requestAccepted ||
    AppNotificationType.taskAssigned ||
    AppNotificationType.taskReviewed => c.success,
    AppNotificationType.mention => c.warning,
    AppNotificationType.directMessage ||
    AppNotificationType.community => c.primary,
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accent = _accentFor(item.type, c);

    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDismiss(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: c.error.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(Icons.delete_outline_rounded, color: c.error),
      ),
      child: GlassContainer(
        borderRadius: 18,
        borderColor: !item.isRead ? accent.withValues(alpha: 0.4) : null,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(item.icon, color: accent, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: item.isRead
                                    ? AppStyles.body14Primary(context)
                                    : AppStyles.body14Bold(context),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _relativeTime(item.createdAt),
                              style: AppStyles.body11Secondary(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppStyles.body12Secondary(context),
                        ),
                      ],
                    ),
                  ),
                  if (!item.isRead) ...[
                    const SizedBox(width: 8),
                    Container(
                      margin: const EdgeInsets.only(top: 5),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: c.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Empty state card shown when no notifications match the selected filter.
class NotificationsEmptyState extends StatelessWidget {
  const NotificationsEmptyState({super.key, required this.unreadOnly});

  final bool unreadOnly;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GlassContainer(
          borderRadius: 22,
          padding: const EdgeInsets.all(26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: c.subtleBlueSurface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.notifications_none_rounded,
                  size: 28,
                  color: c.primary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                unreadOnly ? 'All caught up!' : 'No notifications yet',
                style: AppStyles.title16Bold(context),
              ),
              const SizedBox(height: 4),
              Text(
                'Invitations, join requests, task updates, and mentions will appear here in real time.',
                textAlign: TextAlign.center,
                style: AppStyles.body12Secondary(context),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.settings),
                icon: const Icon(Icons.tune_rounded, size: 16),
                label: Text(
                  'Notification Preferences',
                  style: AppStyles.body12Bold(context, color: c.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
