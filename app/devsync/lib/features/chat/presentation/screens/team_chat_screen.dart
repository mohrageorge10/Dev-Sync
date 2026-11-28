import 'package:devsync/core/animations/app_page_route.dart';
import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/shared/app_bar/custom_app_bar.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/chat/data/models/chat_message.dart';
import 'package:devsync/features/chat/data/repositories/chat_repository.dart';
import 'package:devsync/features/chat/presentation/screens/chat_media_gallery_screen.dart';
import 'package:devsync/features/chat/presentation/widgets/chat_input_bar.dart';
import 'package:devsync/features/chat/presentation/widgets/chat_message_bubble.dart';
import 'package:devsync/features/chat/presentation/widgets/chat_wallpaper_background.dart';
import 'package:devsync/features/my_teams/data/models/models.dart';
import 'package:flutter/material.dart';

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
                              '${channels.length} ${channels.length == 1 ? 'channel' : 'channels'} • ${team.members.length} members',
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
                          ? '${last.senderId == myUid ? 'You' : last.senderName.split(' ').first}: 📷 Photo'
                          : '${last.senderId == myUid ? 'You' : last.senderName.split(' ').first}: 📎 ${last.attachmentName}';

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

// Full-screen WhatsApp-style chat room for a single team channel.
class TeamChannelChatScreen extends StatefulWidget {
  const TeamChannelChatScreen({
    super.key,
    required this.team,
    required this.channel,
  });

  final Team team;
  final ChatChannel channel;

  @override
  State<TeamChannelChatScreen> createState() => _TeamChannelChatScreenState();
}

class _TeamChannelChatScreenState extends State<TeamChannelChatScreen> {
  late final ChatRepository _repo;
  final ScrollController _scrollCtrl = ScrollController();
  final Map<String, GlobalKey> _messageKeys = {};
  final List<String> _pendingMentionIds = [];
  final Set<String> _seenMessageIds = {};
  ChatMessage? _replyingTo;
  bool _showScrollDown = false;
  bool _initialScrolled = false;
  int _lastMessageCount = 0;

  @override
  void initState() {
    super.initState();
    _repo = ServiceLocator.get<ChatRepository>();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final distanceFromBottom =
        _scrollCtrl.position.maxScrollExtent - _scrollCtrl.offset;
    final shouldShow = distanceFromBottom > 60;
    if (shouldShow != _showScrollDown) {
      setState(() => _showScrollDown = shouldShow);
    }
  }

  void _scrollToBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      final target = _scrollCtrl.position.maxScrollExtent;
      if (animated) {
        _scrollCtrl.animateTo(
          target,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      } else {
        _scrollCtrl.jumpTo(target);
      }
    });
  }

  void _jumpToMessage(String messageId) {
    final key = _messageKeys[messageId];
    final ctx = key?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        alignment: 0.4,
      );
    }
  }

  bool _mentionsMe(ChatMessage m, String myUid, Member? myMember) {
    if (m.isDeleted || m.senderId == myUid || m.text.isEmpty) return false;
    final lower = m.text.toLowerCase();
    if (lower.contains('@everyone')) return true;
    final handle = (myMember?.handle ?? '').replaceAll('@', '').toLowerCase();
    if (handle.isNotEmpty && lower.contains('@$handle')) return true;
    final firstName =
        (myMember?.name ?? '').trim().split(' ').first.toLowerCase();
    if (firstName.length >= 3 && lower.contains('@$firstName')) return true;
    return false;
  }

  // Filter team members to only those who have access to this specific chat room.
  List<Member> _roomMembers(String myUid) {
    final chId = widget.channel.id;
    return widget.team.members.where((m) {
      if (m.id == myUid) return false;
      if (chId == 'general') return true;
      final isMemberOwner =
          m.isOwner ||
          (widget.team.ownerId.isNotEmpty && m.id == widget.team.ownerId);
      if (chId == 'trackleaders') {
        return isMemberOwner || m.isTrackLeader;
      }
      if (isMemberOwner) return true;
      final roleKey = ChatChannel.normalizeId(m.role);
      final leaderKey = ChatChannel.normalizeId(m.leaderTrack ?? '');
      return roleKey == chId || leaderKey == chId;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final myUid = _repo.currentUserId ?? '';

    return Scaffold(
      backgroundColor: c.surface,
      appBar: AppBar(
        backgroundColor: c.backgroundPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: 20, color: c.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.channel.label, style: AppStyles.title15Bold(context)),
            Text(
              '${widget.team.name} • ${widget.channel.subtitle}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppStyles.body11Secondary(context),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Media & Files',
            icon: Icon(
              Icons.perm_media_outlined,
              size: 20,
              color: c.textPrimary,
            ),
            onPressed: () => Navigator.of(context).push(
              AppPageRoute(
                builder: (_) => ChatMediaGalleryScreen(
                  title: widget.channel.label,
                  messagesStream: _repo.watchTeamMessages(
                    teamId: widget.team.id,
                    channelId: widget.channel.id,
                  ),
                ),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: c.border),
        ),
      ),
      body: ChatWallpaperBackground(
        child: Column(
          children: [
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: _repo.watchTeamMessages(
                teamId: widget.team.id,
                channelId: widget.channel.id,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = snapshot.data ?? const [];
                if (messages.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.forum_outlined,
                            size: 42,
                            color: c.textSecondary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Welcome to ${widget.channel.label}',
                            style: AppStyles.title15Bold(context),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Start collaborating with your team in real time.',
                            textAlign: TextAlign.center,
                            style: AppStyles.body13Secondary(context),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final myMember = widget.team.members
                    .where((m) => m.id == myUid)
                    .firstOrNull;

                // Track only UNREAD mentions (skip old/already-read ones and mentions already in view at bottom).
                for (var i = 0; i < messages.length; i++) {
                  final m = messages[i];
                  if (_seenMessageIds.add(m.id)) {
                    final isUnreadMention =
                        !m.readBy.contains(myUid) &&
                        _mentionsMe(m, myUid, myMember);
                    final isOffscreenOrAbove =
                        _showScrollDown || i < messages.length - 2;
                    if (isUnreadMention &&
                        isOffscreenOrAbove &&
                        !_pendingMentionIds.contains(m.id)) {
                      _pendingMentionIds.add(m.id);
                    }
                  }
                }
                _pendingMentionIds.removeWhere(
                  (id) => !messages.any((m) => m.id == id && !m.isDeleted),
                );

                // Mark unread incoming messages as read automatically.
                _repo.markTeamMessagesRead(
                  teamId: widget.team.id,
                  messages: messages,
                );
                if (!_initialScrolled || messages.length > _lastMessageCount) {
                  final wasScrolledUp = _showScrollDown && _initialScrolled;
                  _lastMessageCount = messages.length;
                  if (!wasScrolledUp) {
                    _scrollToBottom(animated: _initialScrolled);
                  }
                  _initialScrolled = true;
                }

                final hasFloatingButtons =
                    _showScrollDown || _pendingMentionIds.isNotEmpty;

                return Stack(
                  children: [
                    ListView.builder(
                      controller: _scrollCtrl,
                      padding: EdgeInsets.fromLTRB(
                        12,
                        10,
                        12,
                        hasFloatingButtons ? 64 : 14,
                      ),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final msg = messages[index];
                        final prev = index > 0 ? messages[index - 1] : null;
                        final showDate = prev == null ||
                            !ChatDateDivider.isSameDay(
                              prev.createdAt,
                              msg.createdAt,
                            );
                        final isFirstInGroup = showDate ||
                            prev.senderId != msg.senderId ||
                            msg.createdAt.difference(prev.createdAt).inMinutes >=
                                5;
                        final key = _messageKeys.putIfAbsent(
                          msg.id,
                          () => GlobalKey(),
                        );

                        return Column(
                          key: key,
                          children: [
                            if (showDate) ChatDateDivider(date: msg.createdAt),
                            ChatMessageBubble(
                              message: msg,
                              isMe: msg.senderId == myUid,
                              showSenderHeader: true,
                              isFirstInGroup: isFirstInGroup,
                              onReply: () => setState(() => _replyingTo = msg),
                              onEdit: (nextText) => _repo.editTeamMessage(
                                teamId: widget.team.id,
                                messageId: msg.id,
                                newText: nextText,
                              ),
                              onDelete: () => _repo.deleteTeamMessage(
                                teamId: widget.team.id,
                                messageId: msg.id,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    if (hasFloatingButtons)
                      Positioned(
                        right: 12,
                        bottom: 10,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_pendingMentionIds.isNotEmpty) ...[
                              _ChatJumpFab(
                                tooltip: 'Jump to unread mention',
                                onTap: () {
                                  final targetId = _pendingMentionIds.last;
                                  setState(
                                    () => _pendingMentionIds.remove(targetId),
                                  );
                                  _jumpToMessage(targetId);
                                },
                                badge: '${_pendingMentionIds.length}',
                                child: Text(
                                  '@',
                                  style: AppStyles.title15Bold(
                                    context,
                                    color: c.primary,
                                  ),
                                ),
                              ),
                              if (_showScrollDown) const SizedBox(height: 8),
                            ],
                            if (_showScrollDown)
                              _ChatJumpFab(
                                tooltip: 'Scroll to bottom',
                                onTap: () => _scrollToBottom(),
                                child: Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 22,
                                  color: c.textPrimary,
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          ChatInputBar(
            hintText: 'Message ${widget.channel.label}... (type @ to mention)',
            replyingTo: _replyingTo,
            onCancelReply: () => setState(() => _replyingTo = null),
            mentionCandidates: [
              const MentionCandidate(
                id: 'everyone',
                label: 'Everyone',
                handle: 'everyone',
                subtitle: 'Notify all members in this room',
                isEveryone: true,
              ),
              for (final m in _roomMembers(myUid))
                MentionCandidate(
                  id: m.id,
                  label: m.name,
                  handle: m.handle.replaceAll('@', '').trim().isNotEmpty
                      ? m.handle.replaceAll('@', '').trim()
                      : m.name
                            .toLowerCase()
                            .replaceAll(RegExp(r'[^a-z0-9]'), ''),
                  subtitle: m.role,
                ),
            ],
            onSend: (text, {attachment}) async {
              final reply = _replyingTo;
              if (_replyingTo != null) setState(() => _replyingTo = null);
              await _repo.sendTeamMessage(
                teamId: widget.team.id,
                channelId: widget.channel.id,
                text: text,
                attachment: attachment,
                replyTo: reply,
              );
              _scrollToBottom();
            },
          ),
        ],
        ),
      ),
    );
  }
}

class _ChatJumpFab extends StatelessWidget {
  const _ChatJumpFab({
    required this.tooltip,
    required this.onTap,
    required this.child,
    this.badge,
  });

  final String tooltip;
  final VoidCallback onTap;
  final Widget child;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: c.backgroundPrimary,
            shape: const CircleBorder(),
            elevation: 3,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: c.border),
                ),
                child: child,
              ),
            ),
          ),
          if (badge != null)
            Positioned(
              right: -3,
              top: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: c.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badge!,
                  style: AppStyles.caption10Bold(context, color: c.onPrimary),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
