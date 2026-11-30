import 'package:devsync/core/animations/app_page_route.dart';
import 'package:devsync/core/shared/feedback/app_feedback.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/chat/data/models/chat_message.dart';
import 'package:devsync/features/chat/presentation/screens/chat_attachment_viewer_screen.dart';
import 'package:devsync/features/chat/presentation/widgets/swipe_to_reply.dart';
import 'package:devsync/features/profile/presentation/screens/cv_viewer_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Centered WhatsApp-style date separator pill (Today / Yesterday / Nov 27, 2026).
class ChatDateDivider extends StatelessWidget {
  const ChatDateDivider({super.key, required this.date});

  final DateTime date;

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _label(DateTime dt) {
    final now = DateTime.now();
    if (isSameDay(dt, now)) return 'Today';
    final yesterday = now.subtract(const Duration(days: 1));
    if (isSameDay(dt, yesterday)) return 'Yesterday';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: c.backgroundPrimary,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.border.withValues(alpha: 0.7)),
            boxShadow: const [
              BoxShadow(
                color: AppColors.ambientShadow,
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Text(
            _label(date),
            style: AppStyles.body11Medium(context, color: c.textSecondary),
          ),
        ),
      ),
    );
  }
}

// WhatsApp-style speech bubble with read receipts (gray -> blue ticks), attachments, and long-press actions.
class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    this.showSenderHeader = true,
    this.isFirstInGroup = true,
    this.onReply,
    this.onEdit,
    this.onDelete,
  });

  final ChatMessage message;
  final bool isMe;
  final bool showSenderHeader;
  final bool isFirstInGroup;
  final VoidCallback? onReply;
  final Future<void> Function(String newText)? onEdit;
  final Future<void> Function()? onDelete;

  static const _senderPalette = [
    Color(0xFF2563EB),
    Color(0xFF0D9488),
    Color(0xFF7C3AED),
    Color(0xFFD97706),
    Color(0xFFDB2777),
    Color(0xFF059669),
  ];

  Color _senderColor(String senderId) {
    if (senderId.isEmpty) return _senderPalette.first;
    final hash = senderId.codeUnits.fold<int>(0, (s, c) => s + c);
    return _senderPalette[hash % _senderPalette.length];
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$min $period';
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

  void _openAttachment(BuildContext context) {
    final url = message.attachmentUrl.trim();
    if (url.isEmpty) return;
    final name = message.attachmentName.trim();
    final isPdf =
        !message.isImageAttachment &&
        (name.toLowerCase().endsWith('.pdf') ||
            url.toLowerCase().contains('.pdf'));

    if (isPdf) {
      Navigator.of(context).push(
        AppPageRoute(
          builder: (_) => CvViewerScreen(
            title: name.isNotEmpty ? name : 'Document.pdf',
            url: url,
          ),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      AppPageRoute(
        builder: (_) => ChatAttachmentViewerScreen(
          url: url,
          fileName: name,
          isImage: message.isImageAttachment,
        ),
      ),
    );
  }

  void _showActionsSheet(BuildContext context) {
    if (message.isDeleted) return;
    final c = context.colors;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.backgroundPrimary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: c.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),
            if (onReply != null)
              ListTile(
                leading: Icon(Icons.reply_rounded, color: c.primary),
                title: Text('Reply', style: AppStyles.body14Primary(ctx)),
                onTap: () {
                  Navigator.pop(ctx);
                  onReply?.call();
                },
              ),
            if (message.text.trim().isNotEmpty)
              ListTile(
                leading: Icon(Icons.copy_rounded, color: c.textPrimary),
                title: Text('Copy', style: AppStyles.body14Primary(ctx)),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: message.text));
                  Navigator.pop(ctx);
                  AppFeedback.show(
                    context,
                    message: 'Message copied',
                    type: AppFeedbackType.success,
                  );
                },
              ),
            if (isMe && message.text.trim().isNotEmpty && onEdit != null)
              ListTile(
                leading: Icon(Icons.edit_outlined, color: c.primary),
                title: Text('Edit', style: AppStyles.body14Primary(ctx)),
                onTap: () {
                  Navigator.pop(ctx);
                  _showEditDialog(context);
                },
              ),
            if (isMe && onDelete != null)
              ListTile(
                leading: Icon(Icons.delete_outline_rounded, color: c.error),
                title: Text(
                  'Delete',
                  style: AppStyles.body14Bold(ctx, color: c.error),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  await onDelete?.call();
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showEditDialog(BuildContext context) {
    final c = context.colors;
    final ctrl = TextEditingController(text: message.text);
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: c.backgroundPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Edit message', style: AppStyles.title16Bold(dialogCtx)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLines: 4,
          minLines: 1,
          style: AppStyles.body14Primary(dialogCtx),
          decoration: InputDecoration(
            filled: true,
            fillColor: c.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: c.border),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text('Cancel', style: AppStyles.body14Secondary(dialogCtx)),
          ),
          TextButton(
            onPressed: () async {
              final next = ctrl.text.trim();
              Navigator.pop(dialogCtx);
              if (next.isNotEmpty && next != message.text) {
                await onEdit?.call(next);
              }
            },
            child: Text(
              'Save',
              style: AppStyles.body14Bold(dialogCtx, color: c.primary),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sentBg = isDark
        ? c.primary.withValues(alpha: 0.28)
        : c.subtleBlueSurface;
    final receivedBg = c.backgroundPrimary;
    final showAvatarColumn = !isMe && showSenderHeader;
    final accent = _senderColor(message.senderId);

    return SwipeToReply(
      enabled: onReply != null && !message.isDeleted,
      onReply: onReply,
      child: Padding(
        padding: EdgeInsets.only(
          top: isFirstInGroup ? 8 : 2,
          bottom: 2,
          left: isMe ? 48 : 0,
          right: isMe ? 0 : 48,
        ),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showAvatarColumn) ...[
            SizedBox(
              width: 30,
              child: isFirstInGroup
                  ? CircleAvatar(
                      radius: 14,
                      backgroundColor: accent.withValues(alpha: 0.14),
                      backgroundImage: message.senderPhotoUrl.isNotEmpty
                          ? NetworkImage(message.senderPhotoUrl)
                          : null,
                      child: message.senderPhotoUrl.isEmpty
                          ? Text(
                              _initials(message.senderName),
                              style: AppStyles.caption10Bold(
                                context,
                                color: accent,
                              ),
                            )
                          : null,
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: GestureDetector(
              onLongPress: () => _showActionsSheet(context),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 330),
                padding: const EdgeInsets.fromLTRB(12, 8, 10, 6),
                decoration: BoxDecoration(
                  color: isMe ? sentBg : receivedBg,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(
                      !isMe && isFirstInGroup ? 3 : 16,
                    ),
                    topRight: Radius.circular(
                      isMe && isFirstInGroup ? 3 : 16,
                    ),
                    bottomLeft: const Radius.circular(16),
                    bottomRight: const Radius.circular(16),
                  ),
                  border: Border.all(
                    color: isMe
                        ? c.primary.withValues(alpha: 0.22)
                        : c.border.withValues(alpha: 0.8),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.ambientShadow,
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!isMe && showSenderHeader && isFirstInGroup) ...[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              message.senderName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppStyles.body12Bold(
                                context,
                                color: accent,
                              ),
                            ),
                          ),
                          if (message.senderTrack.isNotEmpty) ...[
                            const SizedBox(width: 5),
                            Text(
                              '• ${message.senderTrack}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppStyles.caption10Secondary(context),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                    ],
                    if (message.isDeleted)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.block_rounded,
                            size: 14,
                            color: c.textSecondary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'This message was deleted',
                            style: AppStyles.body13Secondary(context).copyWith(
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      )
                    else ...[
                      if (message.hasReply) ...[
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 6),
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: c.surface.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(width: 3, color: c.primary),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      9,
                                      6,
                                      9,
                                      6,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          message.replyToSender,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppStyles.body11Bold(
                                            context,
                                            color: c.primary,
                                          ),
                                        ),
                                        const SizedBox(height: 1),
                                        Text(
                                          message.replyToText,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppStyles.body12Secondary(
                                            context,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      if (message.isImageAttachment) ...[
                        GestureDetector(
                          onTap: () => _openAttachment(context),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              message.attachmentUrl,
                              width: 230,
                              height: 170,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                width: 230,
                                height: 90,
                                color: c.surface,
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  color: c.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (message.text.isNotEmpty) const SizedBox(height: 6),
                      ] else if (message.hasAttachment) ...[
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => _openAttachment(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: c.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: c.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.insert_drive_file_outlined,
                                  size: 20,
                                  color: c.primary,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    message.attachmentName.isNotEmpty
                                        ? message.attachmentName
                                        : 'Attachment',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppStyles.body12Bold(
                                      context,
                                      color: c.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.open_in_new_rounded,
                                  size: 14,
                                  color: c.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (message.text.isNotEmpty) const SizedBox(height: 6),
                      ],
                      Wrap(
                        alignment: WrapAlignment.end,
                        crossAxisAlignment: WrapCrossAlignment.end,
                        spacing: 8,
                        runSpacing: 2,
                        children: [
                          if (message.text.isNotEmpty)
                            _MentionRichText(text: message.text),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (message.isEdited) ...[
                                Text(
                                  'edited',
                                  style: AppStyles.caption10Secondary(context)
                                      .copyWith(fontStyle: FontStyle.italic),
                                ),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                _formatTime(message.createdAt),
                                style: AppStyles.caption10Secondary(context),
                              ),
                              if (isMe) ...[
                                const SizedBox(width: 3),
                                Icon(
                                  Icons.done_all_rounded,
                                  size: 14,
                                  // Gray until read by another participant, then turns blue.
                                  color: message.isReadByOthers
                                      ? c.primary
                                      : c.textSecondary,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

// Renders message text with highlighted @mentions (e.g. @everyone, @username).
class _MentionRichText extends StatelessWidget {
  const _MentionRichText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final baseStyle = AppStyles.body14Primary(context);
    final regex = RegExp(r'@[a-zA-Z0-9_.-]+');
    final matches = regex.allMatches(text).toList();
    if (matches.isEmpty) {
      return Text(text, style: baseStyle);
    }

    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final m in matches) {
      if (m.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, m.start)));
      }
      final token = text.substring(m.start, m.end);
      final isEveryone = token.toLowerCase() == '@everyone';
      spans.add(
        TextSpan(
          text: token,
          style: baseStyle.copyWith(
            color: isEveryone ? c.warning : c.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      cursor = m.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return Text.rich(TextSpan(style: baseStyle, children: spans));
  }
}
