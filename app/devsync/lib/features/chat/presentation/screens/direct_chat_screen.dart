import 'package:devsync/core/animations/app_page_route.dart';
import 'package:devsync/core/animations/app_shimmer.dart';
import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/chat/data/models/chat_message.dart';
import 'package:devsync/features/chat/data/repositories/chat_repository.dart';
import 'package:devsync/features/chat/presentation/screens/chat_media_gallery_screen.dart';
import 'package:devsync/features/chat/presentation/widgets/chat_input_bar.dart';
import 'package:devsync/features/chat/presentation/widgets/chat_message_bubble.dart';
import 'package:devsync/features/chat/presentation/widgets/chat_wallpaper_background.dart';
import 'package:flutter/material.dart';

// Real-time 1-on-1 Direct Message screen between two developers.
class DirectChatScreen extends StatefulWidget {
  const DirectChatScreen({
    super.key,
    required this.peerId,
    required this.peerName,
    this.peerTrack = '',
    this.peerPhotoUrl = '',
    this.peerHandle = '',
    this.peerIsOnline = false,
  });

  final String peerId;
  final String peerName;
  final String peerTrack;
  final String peerPhotoUrl;
  final String peerHandle;
  final bool peerIsOnline;

  @override
  State<DirectChatScreen> createState() => _DirectChatScreenState();
}

class _DirectChatScreenState extends State<DirectChatScreen> {
  late final ChatRepository _repo;
  late final String _chatId;
  final ScrollController _scrollCtrl = ScrollController();
  ChatMessage? _replyingTo;
  bool _showScrollDown = false;
  bool _initialScrolled = false;
  int _lastMessageCount = 0;

  @override
  void initState() {
    super.initState();
    _repo = ServiceLocator.get<ChatRepository>();
    final myUid = _repo.currentUserId ?? '';
    _chatId = DirectChatThread.buildChatId(myUid, widget.peerId);
    _scrollCtrl.addListener(_onScroll);
    _repo.ensureDirectChat(
      peerId: widget.peerId,
      peerName: widget.peerName,
      peerTrack: widget.peerTrack,
      peerPhotoUrl: widget.peerPhotoUrl,
      peerHandle: widget.peerHandle,
    );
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
        title: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: c.subtleBlueSurface,
                  backgroundImage: widget.peerPhotoUrl.isNotEmpty
                      ? NetworkImage(widget.peerPhotoUrl)
                      : null,
                  child: widget.peerPhotoUrl.isEmpty
                      ? Text(
                          _initials(widget.peerName),
                          style: AppStyles.body12Bold(context, color: c.primary),
                        )
                      : null,
                ),
                if (widget.peerIsOnline)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: c.success,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: c.backgroundPrimary,
                          width: 1.8,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.peerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyles.title15Bold(context),
                  ),
                  Text(
                    widget.peerIsOnline
                        ? 'Online'
                        : widget.peerTrack.isNotEmpty
                        ? widget.peerTrack
                        : widget.peerHandle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyles.body11Secondary(context).copyWith(
                      color: widget.peerIsOnline ? c.success : c.textSecondary,
                    ),
                  ),
                ],
              ),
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
                  title: widget.peerName,
                  messagesStream: _repo.watchDirectMessages(_chatId),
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
              stream: _repo.watchDirectMessages(_chatId),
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
                            Icons.chat_bubble_outline_rounded,
                            size: 40,
                            color: c.textSecondary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Say hello to ${widget.peerName}',
                            style: AppStyles.title15Bold(context),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Start a direct conversation about projects or collaboration.',
                            textAlign: TextAlign.center,
                            style: AppStyles.body13Secondary(context),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                // Mark unread incoming messages as read automatically.
                _repo.markDirectMessagesRead(
                  chatId: _chatId,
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
                return Stack(
                  children: [
                    ListView.builder(
                      controller: _scrollCtrl,
                      padding: EdgeInsets.fromLTRB(
                        12,
                        10,
                        12,
                        _showScrollDown ? 60 : 14,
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

                        return Column(
                          children: [
                            if (showDate) ChatDateDivider(date: msg.createdAt),
                            ChatMessageBubble(
                              message: msg,
                              isMe: msg.senderId == myUid,
                              showSenderHeader: false,
                              isFirstInGroup: isFirstInGroup,
                              onReply: () => setState(() => _replyingTo = msg),
                              onEdit: (nextText) => _repo.editDirectMessage(
                                chatId: _chatId,
                                messageId: msg.id,
                                newText: nextText,
                              ),
                              onDelete: () => _repo.deleteDirectMessage(
                                chatId: _chatId,
                                messageId: msg.id,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    if (_showScrollDown)
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: Material(
                          color: c.backgroundPrimary,
                          shape: const CircleBorder(),
                          elevation: 3,
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => _scrollToBottom(),
                            child: Container(
                              width: 40,
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: c.border),
                              ),
                              child: Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 24,
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          ChatInputBar(
            hintText: 'Message ${widget.peerName}...',
            replyingTo: _replyingTo,
            onCancelReply: () => setState(() => _replyingTo = null),
            onSend: (text, {attachment}) async {
              final reply = _replyingTo;
              if (_replyingTo != null) setState(() => _replyingTo = null);
              await _repo.sendDirectMessage(
                chatId: _chatId,
                peerId: widget.peerId,
                peerName: widget.peerName,
                peerTrack: widget.peerTrack,
                peerPhotoUrl: widget.peerPhotoUrl,
                peerHandle: widget.peerHandle,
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
