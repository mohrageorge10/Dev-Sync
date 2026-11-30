import 'package:devsync/core/animations/app_page_route.dart';
import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/shared/app_bar/custom_app_bar.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/chat/data/models/chat_message.dart';
import 'package:devsync/features/chat/data/repositories/chat_repository.dart';
import 'package:devsync/features/chat/presentation/screens/team_channel_chat_screen.dart';
import 'package:devsync/features/chat/presentation/widgets/chat_message_bubble.dart';
import 'package:devsync/features/chat/presentation/widgets/chat_wallpaper_background.dart';
import 'package:devsync/features/my_teams/data/models/models.dart';
import 'package:flutter/material.dart';

export 'team_channel_chat_screen.dart';

// WhatsApp-style list of team chat rooms (General, Track Leaders, and role-scoped Track rooms).
class TeamChatScreen extends StatelessWidget {
  const TeamChatScreen({super.key, required this.team});

  final Team team;

  static String _prettyTrackLabel(String raw) {
    final norm = ChatChannel.normalizeId(raw);
    return switch (norm) {
      'uiux' => 'UI/UX',
      'aiml' => 'AI/ML',
      'devops' => 'DevOps',
      'qa' => 'QA',
      _ => raw.trim().isEmpty
          ? raw
          : '${raw.trim()[0].toUpperCase()}${raw.trim().substring(1)}',
    };
  }

  // Returns the role-scoped chat channels accessible to the given user in this team.
  static List<ChatChannel> accessibleChannels(Team team, String myUid) {
    final myMember = team.members.where((m) => m.id == myUid).firstOrNull;
    final isOwner =
        team.isOwner ||
        (team.ownerId.isNotEmpty && team.ownerId == myUid) ||
        myMember?.effectiveRole == TeamRole.owner;
    final isTrackLeader = myMember?.effectiveRole == TeamRole.trackLeader;

    final seen = <String>{'general'};
    final list = <ChatChannel>[
      const ChatChannel(
        id: 'general',
        label: 'General',
        subtitle: 'All team members',
      ),
    ];

    if (isOwner || isTrackLeader) {
      seen.add('trackleaders');
      list.add(
        const ChatChannel(
          id: 'trackleaders',
          label: 'Track Leaders',
          subtitle: 'Owner & Track Leaders',
        ),
      );
    }

    void addTrack(String raw) {
      final clean = raw.trim();
      if (clean.isEmpty) return;
      final id = ChatChannel.normalizeId(clean);
      if (id.isEmpty ||
          id == 'owner' ||
          id == 'projectowner' ||
          id == 'member' ||
          id == 'contributor' ||
          seen.contains(id)) {
        return;
      }
      seen.add(id);
      list.add(
        ChatChannel(
          id: id,
          label: _prettyTrackLabel(clean),
          subtitle: 'Track room',
        ),
      );
    }

    if (isOwner) {
      for (final t in team.projectTracks) {
        addTrack(t);
      }
      for (final m in team.members) {
        if (m.leaderTrack != null) addTrack(m.leaderTrack!);
        addTrack(m.role);
      }
    } else if (myMember != null) {
      if (myMember.leaderTrack != null) addTrack(myMember.leaderTrack!);
      addTrack(myMember.role);
    }

    return list;
  }

  String _relativeTime(DateTime? dt) {
    if (dt == null) return '';
    final now = DateTime.now();
    if (ChatDateDivider.isSameDay(dt, now)) {
      final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final m = dt.minute.toString().padLeft(2, '0');
      return '$h:$m ${dt.hour >= 12 ? 'PM' : 'AM'}';
    }
    final diff = now.difference(dt);
    if (diff.inDays == 1) return 'Yesterday';
    return '${dt.day}/${dt.month}';
  }

  IconData _channelIcon(String id) {
    if (id == 'general') return Icons.groups_rounded;
    if (id == 'trackleaders') return Icons.shield_outlined;
    return Icons.tag_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final repo = ServiceLocator.get<ChatRepository>();
    final myUid = repo.currentUserId ?? '';
    final channels = accessibleChannels(team, myUid);

    return Scaffold(
      backgroundColor: c.surface,
      appBar: CustomAppBar(
        title: '${team.name} Chats',
        showActions: false,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: 20, color: c.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ChatWallpaperBackground(
        child: StreamBuilder<List<ChatMessage>>(
          stream: repo.watchAllTeamMessages(team.id),
          builder: (context, snapshot) {
            final allMessages = snapshot.data ?? const <ChatMessage>[];
            final totalUnread = channels.fold<int>(0, (sum, ch) {
              return sum +
                  allMessages
                      .where(
                        (m) =>
                            m.channelId == ch.id &&
                            !m.isDeleted &&
                            m.senderId != myUid &&
                            !m.readBy.contains(myUid),
                      )
                      .length;
            });

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                // Premium gradient summary banner for the team's channels.
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        c.primary,
                        Color.lerp(c.primary, const Color(0xFF1D4ED8), 0.45)!,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: c.primary.withValues(alpha: 0.22),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(team.icon, color: c.onPrimary, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              team.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppStyles.title16Bold(
                                context,
                                color: c.onPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${channels.length} ${channels.length == 1 ? 'channel' : 'channels'} â€¢ ${team.members.length} members',
                              style: AppStyles.body12Primary(context).copyWith(
                                color: c.onPrimary.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (totalUnread > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '$totalUnread new',
                            style: AppStyles.body11Bold(
                              context,
                              color: c.onPrimary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 10),
                  child: Text(
                    'YOUR CHANNELS',
                    style: AppStyles.body11Bold(
                      context,
                      color: c.textSecondary,
                    ).copyWith(letterSpacing: 0.8),
                  ),
                ),
                for (var index = 0; index < channels.length; index++) ...[
                  if (index > 0) const SizedBox(height: 10),
                  Builder(
                    builder: (context) {
                      final ch = channels[index];
                      final chMessages = allMessages
                          .where((m) => m.channelId == ch.id)
                          .toList();
                      final last =
                          chMessages.isNotEmpty ? chMessages.last : null;
                      final unreadCount = chMessages
                          .where(
                            (m) =>
                                !m.isDeleted &&
                                m.senderId != myUid &&
                                !m.readBy.contains(myUid),
                          )
                          .length;

                      final preview = last == null
                          ? ch.subtitle
                          : last.isDeleted
                          ? 'This message was deleted'
                          : last.text.isNotEmpty
                          ? '${last.senderId == myUid ? 'You' : last.senderName.split(' ').first}: ${last.text}'
                          : last.isImageAttachment
                          ? '${last.senderId == myUid ? 'You' : last.senderName.split(' ').first}: ًں“· Photo'
                          : '${last.senderId == myUid ? 'You' : last.senderName.split(' ').first}: ًں“ژ ${last.attachmentName}';

                      final iconColor = ch.id == 'trackleaders'
                          ? c.warning
                          : c.primary;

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
                                builder: (_) => TeamChannelChatScreen(
                                  team: team,
                                  channel: ch,
                                ),
                              ),
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: unreadCount > 0
                                      ? c.primary.withValues(alpha: 0.35)
                                      : c.border,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          c.subtle(iconColor),
                                          iconColor.withValues(alpha: 0.16),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      _channelIcon(ch.id),
                                      color: iconColor,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                ch.label,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppStyles.title15Bold(
                                                  context,
                                                ),
                                              ),
                                            ),
                                            if (last != null)
                                              Text(
                                                _relativeTime(last.createdAt),
                                                style: AppStyles.body11Secondary(
                                                  context,
                                                ).copyWith(
                                                  color: unreadCount > 0
                                                      ? c.primary
                                                      : c.textSecondary,
                                                  fontWeight: unreadCount > 0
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
                                                style: unreadCount > 0
                                                    ? AppStyles.body13SemiBold(
                                                        context,
                                                      )
                                                    : AppStyles.body13Secondary(
                                                        context,
                                                      ),
                                              ),
                                            ),
                                            if (unreadCount > 0) ...[
                                              const SizedBox(width: 8),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 7,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: c.primary,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Text(
                                                  '$unreadCount',
                                                  style:
                                                      AppStyles.caption10Bold(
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
                                  const SizedBox(width: 6),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 18,
                                    color: c.textSecondary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
