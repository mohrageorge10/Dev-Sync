import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/shared/app_bar/custom_app_bar.dart';
import 'package:devsync/core/shared/feedback/app_feedback.dart';
import 'package:devsync/core/shared/glass/app_glass.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/notifications/data/models/app_notification.dart';
import 'package:devsync/features/notifications/data/repositories/notifications_repository.dart';
import 'package:devsync/features/notifications/presentation/utils/notification_navigator.dart';
import 'package:devsync/features/notifications/presentation/widgets/notification_tile.dart';
import 'package:flutter/material.dart';

// Real-time Notifications center with category filters and swipe-to-dismiss.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationsRepository _repo;
  int _filter = 0; // 0: All, 1: Unread, 2: Teams, 3: Chat

  static const _filters = ['All', 'Unread', 'Teams', 'Chat'];

  @override
  void initState() {
    super.initState();
    _repo = ServiceLocator.get<NotificationsRepository>();
  }

  Future<void> _onTapNotification(AppNotification item) async {
    if (!item.isRead) {
      await _repo.markAsRead(item.id);
    }
    if (!mounted) return;
    await NotificationNavigator.openNotification(context, item);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: CustomAppBar(
        title: 'Notifications',
        showActions: false,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: 20, color: c.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        extraActions: [
          IconButton(
            tooltip: 'Mark all as read',
            icon: Icon(Icons.done_all_rounded, size: 20, color: c.primary),
            onPressed: () async {
              await _repo.markAllAsRead();
              if (context.mounted) {
                AppFeedback.show(
                  context,
                  message: 'All notifications marked as read',
                  type: AppFeedbackType.success,
                );
              }
            },
          ),
          IconButton(
            tooltip: 'Clear all',
            icon: Icon(
              Icons.delete_sweep_outlined,
              size: 20,
              color: c.textSecondary,
            ),
            onPressed: () async {
              await _repo.clearAll();
              if (context.mounted) {
                AppFeedback.show(
                  context,
                  message: 'Notifications cleared',
                  type: AppFeedbackType.info,
                );
              }
            },
          ),
        ],
      ),
      body: GlassScaffoldBackground(
        child: SafeArea(
          bottom: false,
          child: StreamBuilder<List<AppNotification>>(
            stream: _repo.watchMyNotifications(),
            initialData: _repo.lastNotifications,
            builder: (context, snapshot) {
              final all = snapshot.data ?? const <AppNotification>[];
              final filtered = all.where((n) {
                return switch (_filter) {
                  1 => !n.isRead,
                  2 => n.isTeamRelated,
                  3 => n.isChatRelated,
                  _ => true,
                };
              }).toList();

              return Column(
                children: [
                  SizedBox(
                    height: 50,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                      itemCount: _filters.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final selected = _filter == i;
                        final count =
                            i == 1 ? all.where((n) => !n.isRead).length : 0;
                        return ChoiceChip(
                          selected: selected,
                          showCheckmark: false,
                          label: Text(
                            count > 0 ? '${_filters[i]} ($count)' : _filters[i],
                            style: AppStyles.body12Bold(
                              context,
                              color: selected ? c.onPrimary : c.textSecondary,
                            ),
                          ),
                          selectedColor: c.primary,
                          backgroundColor: c.backgroundPrimary.withValues(
                            alpha: 0.72,
                          ),
                          side: BorderSide(
                            color: selected ? c.primary : c.border,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          onSelected: (_) => setState(() => _filter = i),
                        );
                      },
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? NotificationsEmptyState(unreadOnly: _filter == 1)
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, index) {
                              final item = filtered[index];
                              return NotificationTile(
                                item: item,
                                onTap: () => _onTapNotification(item),
                                onDismiss: () =>
                                    _repo.deleteNotification(item.id),
                              );
                            },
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
