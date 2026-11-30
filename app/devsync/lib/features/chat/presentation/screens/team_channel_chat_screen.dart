import 'package:devsync/core/animations/app_page_route.dart';
import 'package:devsync/core/animations/app_shimmer.dart';
import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/chat/data/models/chat_message.dart';
import 'package:devsync/features/chat/data/repositories/chat_repository.dart';
import 'package:devsync/features/chat/presentation/screens/chat_media_gallery_screen.dart';
import 'package:devsync/features/chat/presentation/widgets/ai_chat_summary_sheet.dart';
import 'package:devsync/features/chat/presentation/widgets/chat_input_bar.dart';
import 'package:devsync/features/chat/presentation/widgets/chat_message_bubble.dart';
import 'package:devsync/features/chat/presentation/widgets/chat_wallpaper_background.dart';
import 'package:devsync/features/my_teams/data/models/models.dart';
import 'package:flutter/material.dart';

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
  List<ChatMessage> _unreadSnapshot = const [];
  bool _capturedInitialUnread = false;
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
              '${widget.team.name} â€¢ ${widget.channel.subtitle}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppStyles.body11Secondary(context),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _unreadSnapshot.length >= 10
                ? 'Summarize ${_unreadSnapshot.length} unread messages'
                : 'AI Summary unlocks at 10+ unread messages',
            icon: Icon(
              Icons.auto_awesome_rounded,
              size: 20,
              color: _unreadSnapshot.length >= 10
                  ? c.primary
                  : c.textSecondary.withValues(alpha: 0.4),
            ),
            onPressed: _unreadSnapshot.length >= 10
                ? () => showAiChatSummarySheet(
                    context,
                    roomName: '${widget.team.name} • ${widget.channel.label}',
                    unreadMessages: _unreadSnapshot,
                  )
                : null,
          ),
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
                  return const ChatMessagesShimmer();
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

                // Capture unread messages once on room entry before marking them read.
                if (!_capturedInitialUnread) {
                  _capturedInitialUnread = true;
                  final unread = messages
                      .where(
                        (m) =>
                            !m.isDeleted &&
                            m.senderId != myUid &&
                            !m.readBy.contains(myUid),
                      )
                      .toList();
                  if (unread.isNotEmpty) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) setState(() => _unreadSnapshot = unread);
                    });
                  }
                }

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
                teamName: widget.team.name,
                channelLabel: widget.channel.label,
                roomMembers: [
                  for (final m in _roomMembers(myUid))
                    (id: m.id, name: m.name, handle: m.handle),
                ],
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
