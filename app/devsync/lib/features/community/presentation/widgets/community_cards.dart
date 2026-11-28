import 'package:devsync/core/shared/glass/app_glass.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/chat/data/models/chat_message.dart';
import 'package:devsync/features/chat/presentation/widgets/chat_message_bubble.dart';
import 'package:devsync/features/community/data/models/track_community.dart';
import 'package:devsync/features/community/data/repositories/community_repository.dart';
import 'package:flutter/material.dart';

// Frosted-glass banner card for the user's auto-joined primary track community.
class PrimaryCommunityBanner extends StatelessWidget {
  const PrimaryCommunityBanner({
    super.key,
    required this.repo,
    required this.community,
    required this.onTap,
  });

  final CommunityRepository repo;
  final TrackCommunity community;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final myUid = repo.currentUserId ?? '';

    return StreamBuilder<List<ChatMessage>>(
      stream: repo.watchCommunityMessages(community.id),
      builder: (context, msgSnap) {
        final msgs = msgSnap.data ?? const <ChatMessage>[];
        final last = msgs.isNotEmpty ? msgs.last : null;
        final unread = msgs
            .where(
              (m) =>
                  !m.isDeleted &&
                  m.senderId != myUid &&
                  !m.readBy.contains(myUid),
            )
            .length;
        final preview = _formatPreview(last, myUid, community.description);

        return GlassContainer(
          borderRadius: 20,
          opacity: isDark ? 0.62 : 0.78,
          borderColor: community.accentColor.withValues(
            alpha: isDark ? 0.32 : 0.25,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: community.accentColor.withValues(
                              alpha: isDark ? 0.22 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            community.icon,
                            color: community.accentColor,
                            size: 23,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                community.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppStyles.title16Bold(context),
                              ),
                              const SizedBox(height: 3),
                              StreamBuilder<List<CommunityMember>>(
                                stream: repo.watchCommunityMembers(
                                  community.id,
                                ),
                                builder: (_, mSnap) {
                                  final members =
                                      mSnap.data ?? const <CommunityMember>[];
                                  final online =
                                      members.where((m) => m.isOnline).length;
                                  final devLabel = members.length == 1
                                      ? '1 developer'
                                      : '${members.length} developers';
                                  return Row(
                                    children: [
                                      Text(
                                        devLabel,
                                        style: AppStyles.body12Secondary(
                                          context,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          color: online > 0
                                              ? c.success
                                              : c.textSecondary,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '$online online',
                                        style: AppStyles.body12Secondary(
                                          context,
                                        ).copyWith(
                                          color: online > 0
                                              ? c.success
                                              : c.textSecondary,
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: unread > 0
                                ? c.primary
                                : community.accentColor.withValues(
                                    alpha: isDark ? 0.22 : 0.11,
                                  ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            unread > 0 ? '$unread new' : 'Primary',
                            style: AppStyles.body11Bold(
                              context,
                              color: unread > 0
                                  ? c.onPrimary
                                  : community.accentColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: c.surface.withValues(
                          alpha: isDark ? 0.55 : 0.72,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: c.border.withValues(alpha: 0.7),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              preview,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppStyles.body12Secondary(context),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: community.accentColor,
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

// Card for joined or discoverable track communities.
class CommunityCard extends StatelessWidget {
  const CommunityCard({
    super.key,
    required this.repo,
    required this.community,
    required this.isPrimary,
    required this.isJoined,
    required this.onTap,
    this.onToggleJoin,
  });

  final CommunityRepository repo;
  final TrackCommunity community;
  final bool isPrimary;
  final bool isJoined;
  final VoidCallback onTap;
  final VoidCallback? onToggleJoin;

  String _relativeTime(DateTime dt) {
    final now = DateTime.now();
    if (ChatDateDivider.isSameDay(dt, now)) {
      final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final m = dt.minute.toString().padLeft(2, '0');
      return '$h:$m ${dt.hour >= 12 ? 'PM' : 'AM'}';
    }
    return now.difference(dt).inDays == 1
        ? 'Yesterday'
        : '${dt.day}/${dt.month}';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final myUid = repo.currentUserId ?? '';

    // Skip live message listener for unjoined explore-only tracks.
    if (!isJoined) {
      return _buildCard(
        context,
        c: c,
        preview: community.description,
        last: null,
        unread: 0,
      );
    }

    return StreamBuilder<List<ChatMessage>>(
      stream: repo.watchCommunityMessages(community.id),
      builder: (context, msgSnap) {
        final msgs = msgSnap.data ?? const <ChatMessage>[];
        final last = msgs.isNotEmpty ? msgs.last : null;
        final unread = msgs
            .where(
              (m) =>
                  !m.isDeleted &&
                  m.senderId != myUid &&
                  !m.readBy.contains(myUid),
            )
            .length;
        return _buildCard(
          context,
          c: c,
          preview: _formatPreview(last, myUid, community.description),
          last: last,
          unread: unread,
        );
      },
    );
  }

  Widget _buildCard(
    BuildContext context, {
    required AppColors c,
    required String preview,
    required ChatMessage? last,
    required int unread,
  }) {
    return GlassContainer(
      borderRadius: 16,
      borderColor: unread > 0
          ? community.accentColor.withValues(alpha: 0.4)
          : null,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: community.accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    community.icon,
                    color: community.accentColor,
                    size: 21,
                  ),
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
                              community.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppStyles.body14Bold(context),
                            ),
                          ),
                          if (isJoined && last != null)
                            Text(
                              _relativeTime(last.createdAt),
                              style: AppStyles.body11Secondary(context)
                                  .copyWith(
                                    color: unread > 0
                                        ? c.primary
                                        : c.textSecondary,
                                    fontWeight: unread > 0
                                        ? FontWeight.w700
                                        : FontWeight.w400,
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
                              style: unread > 0
                                  ? AppStyles.body13SemiBold(context)
                                  : AppStyles.body12Secondary(context),
                            ),
                          ),
                          if (unread > 0) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: c.primary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$unread',
                                style: AppStyles.caption10Bold(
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
                if (!isJoined && onToggleJoin != null) ...[
                  const SizedBox(width: 10),
                  TextButton(
                    onPressed: onToggleJoin,
                    style: TextButton.styleFrom(
                      backgroundColor: c.subtleBlueSurface,
                      foregroundColor: c.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      'Join',
                      style: AppStyles.body12Bold(context, color: c.primary),
                    ),
                  ),
                ] else if (isPrimary) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: c.subtleBlueSurface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Primary',
                      style: AppStyles.caption10Bold(
                        context,
                        color: c.primary,
                      ),
                    ),
                  ),
                ] else ...[
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: c.textSecondary,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _formatPreview(ChatMessage? last, String myUid, String fallback) {
  if (last == null) return fallback;
  if (last.isDeleted) return 'This message was deleted';
  final sender =
      last.senderId == myUid ? 'You' : last.senderName.split(' ').first;
  if (last.text.isNotEmpty) return '$sender: ${last.text}';
  if (last.isImageAttachment) return '$sender: 📷 Photo';
  return '$sender: 📎 ${last.attachmentName}';
}
