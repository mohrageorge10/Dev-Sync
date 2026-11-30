import 'package:devsync/core/animations/app_page_route.dart';
import 'package:devsync/core/animations/app_shimmer.dart';
import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/shared/feedback/app_feedback.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/chat/data/models/chat_message.dart';
import 'package:devsync/features/chat/presentation/screens/chat_media_gallery_screen.dart';
import 'package:devsync/features/chat/presentation/widgets/ai_chat_summary_sheet.dart';
import 'package:devsync/features/chat/presentation/widgets/chat_input_bar.dart';
import 'package:devsync/features/chat/presentation/widgets/chat_message_bubble.dart';
import 'package:devsync/features/chat/presentation/widgets/chat_wallpaper_background.dart';
import 'package:devsync/features/community/data/models/track_community.dart';
import 'package:devsync/features/community/data/repositories/community_repository.dart';
import 'package:devsync/features/community/presentation/widgets/community_members_sheet.dart';
import 'package:flutter/material.dart';

// Full-screen real-time discussion room for a developer Track Community.
class CommunityChatScreen extends StatefulWidget {
  const CommunityChatScreen({
    super.key,
    required this.community,
    required this.isPrimaryTrack,
    required this.initiallyJoined,
  });

  final TrackCommunity community;
  final bool isPrimaryTrack;
  final bool initiallyJoined;

  @override
  State<CommunityChatScreen> createState() => _CommunityChatScreenState();
}

class _CommunityChatScreenState extends State<CommunityChatScreen> {
  late final CommunityRepository _repo;
  final ScrollController _scrollCtrl = ScrollController();
  final Map<String, GlobalKey> _messageKeys = {};
  final List<String> _pendingMentionIds = [];
  final Set<String> _seenMessageIds = {};
  List<ChatMessage> _unreadSnapshot = const [];
  bool _capturedInitialUnread = false;

  late bool _isJoined;
  ChatMessage? _replyingTo;
  bool _showScrollDown = false;
  bool _initialScrolled = false;
  int _lastMessageCount = 0;

  @override
  void initState() {
    super.initState();
    _repo = ServiceLocator.get<CommunityRepository>();
    _isJoined = widget.isPrimaryTrack || widget.initiallyJoined;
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
    final ctx = _messageKeys[messageId]?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        alignment: 0.4,
      );
    }
  }

  bool _mentionsMe(ChatMessage m, String myUid, CommunityMember? me) {
    if (m.isDeleted || m.senderId == myUid || m.text.isEmpty) return false;
    final lower = m.text.toLowerCase();
    if (lower.contains('@everyone')) return true;
    final handle = (me?.handle ?? '').replaceAll('@', '').toLowerCase();
    if (handle.isNotEmpty && lower.contains('@$handle')) return true;
    final firstName = (me?.name ?? '').trim().split(' ').first.toLowerCase();
    if (firstName.length >= 3 && lower.contains('@$firstName')) return true;
    return false;
  }

  Future<void> _handleJoinToggle() async {
    if (widget.isPrimaryTrack) return;
    if (_isJoined) {
      await _repo.leaveCommunity(widget.community.id);
      if (!mounted) return;
      setState(() => _isJoined = false);
      AppFeedback.show(
        context,
        message: 'Left ${widget.community.name}',
        type: AppFeedbackType.info,
      );
    } else {
      await _repo.joinCommunity(widget.community.id);
      if (!mounted) return;
      setState(() => _isJoined = true);
      AppFeedback.show(
        context,
        message: 'Joined ${widget.community.name}!',
        type: AppFeedbackType.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final myUid = _repo.currentUserId ?? '';

    return StreamBuilder<List<CommunityMember>>(
      stream: _repo.watchCommunityMembers(widget.community.id),
      builder: (context, memberSnap) {
        final members = memberSnap.data ?? const <CommunityMember>[];
        final onlineCount = members.where((m) => m.isOnline).length;
        final me = members.where((m) => m.id == myUid).firstOrNull;
        final mentionCandidates = [
          const MentionCandidate(
            id: 'everyone',
            label: 'Everyone',
            handle: 'everyone',
            subtitle: 'Notify all developers in this community',
            isEveryone: true,
          ),
          for (final m in members.where((m) => m.id != myUid))
            MentionCandidate(
              id: m.id,
              label: m.name,
              handle: m.handle.replaceAll('@', '').trim().isNotEmpty
                  ? m.handle.replaceAll('@', '').trim()
                  : m.name
                        .toLowerCase()
                        .replaceAll(RegExp(r'[^a-z0-9]'), ''),
              subtitle: m.track,
            ),
        ];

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
            title: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => showCommunityMembersSheet(
                context,
                community: widget.community,
                members: members,
                currentUserId: myUid,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: widget.community.accentColor.withValues(
                          alpha: 0.16,
                        ),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        widget.community.icon,
                        color: widget.community.accentColor,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.community.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppStyles.title15Bold(context),
                          ),
                          Text(
                            '${members.length} developers • $onlineCount online',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppStyles.body11Secondary(context).copyWith(
                              color: onlineCount > 0
                                  ? c.success
                                  : c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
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
                        roomName: widget.community.name,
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
                      title: widget.community.name,
                      messagesStream: _repo.watchCommunityMessages(
                        widget.community.id,
                      ),
                    ),
                  ),
                ),
              ),
              if (!widget.isPrimaryTrack)
                IconButton(
                  tooltip: _isJoined ? 'Leave community' : 'Join community',
                  icon: Icon(
                    _isJoined
                        ? Icons.exit_to_app_rounded
                        : Icons.group_add_outlined,
                    size: 20,
                    color: _isJoined ? c.error : c.primary,
                  ),
                  onPressed: _handleJoinToggle,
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
                    stream: _repo.watchCommunityMessages(widget.community.id),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return const ChatMessagesShimmer();
                      }
                      final messages = snapshot.data ?? const <ChatMessage>[];
                      if (messages.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Container(
                              padding: const EdgeInsets.all(22),
                              decoration: BoxDecoration(
                                color: c.backgroundPrimary,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: c.border),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    widget.community.icon,
                                    size: 38,
                                    color: widget.community.accentColor,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Welcome to ${widget.community.name}',
                                    textAlign: TextAlign.center,
                                    style: AppStyles.title15Bold(context),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.community.description,
                                    textAlign: TextAlign.center,
                                    style: AppStyles.body12Secondary(context),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }

                      for (var i = 0; i < messages.length; i++) {
                        final m = messages[i];
                        if (_seenMessageIds.add(m.id)) {
                          final isUnreadMention =
                              !m.readBy.contains(myUid) &&
                              _mentionsMe(m, myUid, me);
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
                        (id) =>
                            !messages.any((m) => m.id == id && !m.isDeleted),
                      );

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
                            if (mounted) {
                              setState(() => _unreadSnapshot = unread);
                            }
                          });
                        }
                      }

                      if (_isJoined) {
                        _repo.markCommunityMessagesRead(
                          trackId: widget.community.id,
                          messages: messages,
                        );
                      }

                      if (!_initialScrolled ||
                          messages.length > _lastMessageCount) {
                        final wasScrolledUp =
                            _showScrollDown && _initialScrolled;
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
                              final prev =
                                  index > 0 ? messages[index - 1] : null;
                              final showDate = prev == null ||
                                  !ChatDateDivider.isSameDay(
                                    prev.createdAt,
                                    msg.createdAt,
                                  );
                              final isFirstInGroup = showDate ||
                                  prev.senderId != msg.senderId ||
                                  msg.createdAt
                                          .difference(prev.createdAt)
                                          .inMinutes >=
                                      5;
                              final key = _messageKeys.putIfAbsent(
                                msg.id,
                                () => GlobalKey(),
                              );

                              return Column(
                                key: key,
                                children: [
                                  if (showDate)
                                    ChatDateDivider(date: msg.createdAt),
                                  ChatMessageBubble(
                                    message: msg,
                                    isMe: msg.senderId == myUid,
                                    showSenderHeader: true,
                                    isFirstInGroup: isFirstInGroup,
                                    onReply: _isJoined
                                        ? () =>
                                              setState(() => _replyingTo = msg)
                                        : null,
                                    onEdit: (nextText) =>
                                        _repo.editCommunityMessage(
                                          trackId: widget.community.id,
                                          messageId: msg.id,
                                          newText: nextText,
                                        ),
                                    onDelete: () =>
                                        _repo.deleteCommunityMessage(
                                          trackId: widget.community.id,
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
                                    _CommunityJumpFab(
                                      tooltip: 'Jump to unread mention',
                                      badge: '${_pendingMentionIds.length}',
                                      onTap: () {
                                        final targetId =
                                            _pendingMentionIds.last;
                                        setState(
                                          () => _pendingMentionIds.remove(
                                            targetId,
                                          ),
                                        );
                                        _jumpToMessage(targetId);
                                      },
                                      child: Text(
                                        '@',
                                        style: AppStyles.title15Bold(
                                          context,
                                          color: c.primary,
                                        ),
                                      ),
                                    ),
                                    if (_showScrollDown)
                                      const SizedBox(height: 8),
                                  ],
                                  if (_showScrollDown)
                                    _CommunityJumpFab(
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
                if (_isJoined)
                  ChatInputBar(
                    hintText:
                        'Discuss with ${widget.community.shortLabel} devs... (@ to mention)',
                    mentionCandidates: mentionCandidates,
                    replyingTo: _replyingTo,
                    onCancelReply: () => setState(() => _replyingTo = null),
                    onSend: (text, {attachment}) {
                      final reply = _replyingTo;
                      if (reply != null) setState(() => _replyingTo = null);
                      return _repo.sendCommunityMessage(
                        trackId: widget.community.id,
                        communityName: widget.community.name,
                        members: members,
                        text: text,
                        attachment: attachment,
                        replyTo: reply,
                      );
                    },
                  )
                else
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    decoration: BoxDecoration(
                      color: c.backgroundPrimary,
                      border: Border(top: BorderSide(color: c.border)),
                    ),
                    child: SafeArea(
                      top: false,
                      child: SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: widget.community.accentColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _handleJoinToggle,
                          icon: const Icon(Icons.group_add_rounded, size: 18),
                          label: Text(
                            'Join ${widget.community.name} to participate',
                            style: AppStyles.body13Bold(
                              context,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CommunityJumpFab extends StatelessWidget {
  const _CommunityJumpFab({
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
            elevation: 3,
            shadowColor: Colors.black26,
            shape: CircleBorder(side: BorderSide(color: c.border)),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(
                width: 40,
                height: 40,
                child: Center(child: child),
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
