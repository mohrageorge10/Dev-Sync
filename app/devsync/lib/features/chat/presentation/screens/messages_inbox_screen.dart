import 'package:devsync/core/animations/app_page_route.dart';
import 'package:devsync/core/animations/app_shimmer.dart';
import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/shared/app_bar/custom_app_bar.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/chat/data/models/chat_message.dart';
import 'package:devsync/features/chat/data/repositories/chat_repository.dart';
import 'package:devsync/features/chat/presentation/screens/direct_chat_screen.dart';
import 'package:devsync/features/chat/presentation/widgets/chat_wallpaper_background.dart';
import 'package:flutter/material.dart';

// Real-time inbox listing all direct 1-on-1 conversations for the current user.
class MessagesInboxScreen extends StatelessWidget {
  const MessagesInboxScreen({super.key});

  String _relativeTime(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'D';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final repo = ServiceLocator.get<ChatRepository>();
    final myUid = repo.currentUserId ?? '';

    return Scaffold(
      backgroundColor: c.surface,
      appBar: CustomAppBar(
        title: 'Messages',
        showActions: false,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: 20, color: c.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ChatWallpaperBackground(
        child: StreamBuilder<List<DirectChatThread>>(
          stream: repo.watchMyDirectChats(),
          initialData: repo.hasDirectChatsSnapshot
              ? repo.lastDirectChats
              : null,
          builder: (context, snapshot) {
            final Widget content;
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              content = const ChatListShimmer(key: ValueKey('inbox_shimmer'));
            } else {
              final threads = snapshot.data ?? const [];
              if (threads.isEmpty) {
                content = Center(
                  key: const ValueKey('inbox_empty'),
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: c.backgroundPrimary,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: c.border),
                        boxShadow: [
                          BoxShadow(
                            color: c.primary.withValues(alpha: 0.06),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: c.subtleBlueSurface,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 28,
                              color: c.primary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No messages yet',
                            style: AppStyles.title16Bold(context),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Visit any developer profile and tap Message to start a conversation.',
                            textAlign: TextAlign.center,
                            style: AppStyles.body13Secondary(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              } else {
                content = ListView.separated(
                  key: const ValueKey('inbox_list'),
                  padding: const EdgeInsets.all(16),
                  itemCount: threads.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final t = threads[index];
                    final preview = t.lastMessage.isEmpty
                        ? 'Start chatting...'
                        : (t.lastSenderId == myUid
                            ? 'You: ${t.lastMessage}'
                            : t.lastMessage);

                    return Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: c.primary.withValues(alpha: 0.05),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Material(
                        color: c.backgroundPrimary,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => Navigator.of(context).push(
                            AppPageRoute(
                              builder: (_) => DirectChatScreen(
                                peerId: t.peerId,
                                peerName: t.peerName,
                                peerTrack: t.peerTrack,
                                peerPhotoUrl: t.peerPhotoUrl,
                                peerHandle: t.peerHandle,
                              ),
                            ),
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: t.unreadCount > 0
                                    ? c.primary.withValues(alpha: 0.35)
                                    : c.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 22,
                                  backgroundColor: c.subtleBlueSurface,
                                  backgroundImage: t.peerPhotoUrl.isNotEmpty
                                      ? NetworkImage(t.peerPhotoUrl)
                                      : null,
                                  child: t.peerPhotoUrl.isEmpty
                                      ? Text(
                                          _initials(t.peerName),
                                          style: AppStyles.body13Bold(
                                            context,
                                            color: c.primary,
                                          ),
                                        )
                                      : null,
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
                                              t.peerName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppStyles.body14Bold(context),
                                            ),
                                          ),
                                          Text(
                                            _relativeTime(t.lastMessageAt),
                                            style: t.unreadCount > 0
                                                ? AppStyles.body11Bold(
                                                    context,
                                                    color: c.primary,
                                                  )
                                                : AppStyles.body11Secondary(
                                                    context,
                                                  ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              preview,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: t.unreadCount > 0
                                                  ? AppStyles.body13SemiBold(
                                                      context,
                                                    )
                                                  : AppStyles.body13Secondary(
                                                      context,
                                                    ),
                                            ),
                                          ),
                                          if (t.unreadCount > 0) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              constraints: const BoxConstraints(
                                                minWidth: 20,
                                                minHeight: 20,
                                              ),
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                color: c.primary,
                                                borderRadius: BorderRadius.circular(
                                                  10,
                                                ),
                                              ),
                                              child: Text(
                                                t.unreadCount > 99
                                                    ? '99+'
                                                    : '${t.unreadCount}',
                                                style: AppStyles.body11Bold(
                                                  context,
                                                  color: c.onPrimary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              }
            }

            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: content,
            );
          },
        ),
      ),
    );
  }
}
