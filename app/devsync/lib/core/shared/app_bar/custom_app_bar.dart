import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/routing/app_routes.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/chat/data/models/chat_message.dart';
import 'package:devsync/features/chat/data/repositories/chat_repository.dart';
import 'package:flutter/material.dart';

// Reusable top app bar.
class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CustomAppBar({
    super.key,
    required this.title,
    this.leading,
    this.showActions = true,
    this.onNotificationTap,
    this.extraActions = const [],
  });

  final String title;
  final Widget? leading;
  final bool showActions;
  final VoidCallback? onNotificationTap;
  final List<Widget> extraActions;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppBar(
      backgroundColor: c.backgroundPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      leadingWidth: 64,
      leading: leading == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(left: 16),
              child: leading,
            ),
      titleSpacing: 8,
      title: Text(title, style: AppStyles.title16Bold(context)),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: c.border),
      ),
      actions: [
        ...extraActions,
        if (showActions) ...[
          _MessagesActionButton(
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.messagesInbox),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              onPressed: onNotificationTap ?? () {},
              icon: Icon(
                Icons.notifications_none_rounded,
                color: c.textPrimary,
                size: 22,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// AppBar Messages icon with live unread badge count across direct chats.
class _MessagesActionButton extends StatelessWidget {
  const _MessagesActionButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (!ServiceLocator.isRegistered<ChatRepository>()) {
      return IconButton(
        tooltip: 'Messages',
        onPressed: onPressed,
        icon: Icon(
          Icons.chat_bubble_outline_rounded,
          color: c.textPrimary,
          size: 20,
        ),
      );
    }

    return StreamBuilder<List<DirectChatThread>>(
      stream: ServiceLocator.get<ChatRepository>().watchMyDirectChats(),
      builder: (context, snapshot) {
        final unread = (snapshot.data ?? const <DirectChatThread>[]).fold<int>(
          0,
          (sum, t) => sum + t.unreadCount,
        );
        return IconButton(
          tooltip: 'Messages',
          onPressed: onPressed,
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                Icons.chat_bubble_outline_rounded,
                color: c.textPrimary,
                size: 20,
              ),
              if (unread > 0)
                Positioned(
                  right: -6,
                  top: -5,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.error,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      unread > 99 ? '99+' : '$unread',
                      style: AppStyles.body11Bold(
                        context,
                        color: c.onPrimary,
                      ).copyWith(fontSize: 9.5),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
