import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/services/cloudinary/cloudinary_service.dart';
import 'package:devsync/core/shared/feedback/app_feedback.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/chat/data/models/chat_message.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

// Mentionable candidate shown when typing '@' in Team Chat.
class MentionCandidate {
  const MentionCandidate({
    required this.id,
    required this.label,
    required this.handle,
    this.subtitle = '',
    this.isEveryone = false,
  });

  final String id;
  final String label;
  final String handle;
  final String subtitle;
  final bool isEveryone;
}

// WhatsApp-style floating pill composer with image/file attachment picker, @mentions, and send button.
class ChatInputBar extends StatefulWidget {
  const ChatInputBar({
    super.key,
    required this.onSend,
    this.hintText = 'Message',
    this.mentionCandidates = const [],
    this.replyingTo,
    this.onCancelReply,
  });

  final Future<void> Function(String text, {ChatAttachment? attachment}) onSend;
  final String hintText;
  final List<MentionCandidate> mentionCandidates;
  final ChatMessage? replyingTo;
  final VoidCallback? onCancelReply;

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  final TextEditingController _ctrl = TextEditingController();
  bool _sending = false;
  bool _uploading = false;
  ChatAttachment? _pendingAttachment;
  String? _mentionQuery;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _updateMentionQuery() {
    if (widget.mentionCandidates.isEmpty) {
      _mentionQuery = null;
      return;
    }
    final text = _ctrl.text;
    final cursor = _ctrl.selection.baseOffset;
    final beforeCursor = (cursor >= 0 && cursor <= text.length)
        ? text.substring(0, cursor)
        : text;
    final match = RegExp(r'(^|\s)@([a-zA-Z0-9_.-]*)$').firstMatch(beforeCursor);
    _mentionQuery = match?.group(2)?.toLowerCase();
  }

  List<MentionCandidate> get _filteredMentions {
    final q = _mentionQuery;
    if (q == null) return const [];
    if (q.isEmpty) return widget.mentionCandidates;
    return widget.mentionCandidates
        .where(
          (m) =>
              m.handle.toLowerCase().contains(q) ||
              m.label.toLowerCase().contains(q),
        )
        .toList();
  }

  void _insertMention(MentionCandidate candidate) {
    final text = _ctrl.text;
    final cursor = _ctrl.selection.baseOffset;
    final safeCursor = (cursor >= 0 && cursor <= text.length)
        ? cursor
        : text.length;
    final before = text.substring(0, safeCursor);
    final after = text.substring(safeCursor);
    final match = RegExp(r'(^|\s)@([a-zA-Z0-9_.-]*)$').firstMatch(before);
    if (match == null) return;
    final prefix = before.substring(0, match.start) + (match.group(1) ?? '');
    final insertion = '@${candidate.handle} ';
    final nextText = '$prefix$insertion$after';
    setState(() {
      _ctrl.value = TextEditingValue(
        text: nextText,
        selection: TextSelection.collapsed(
          offset: prefix.length + insertion.length,
        ),
      );
      _mentionQuery = null;
    });
  }

  void _openAttachmentSheet() {
    if (_uploading) return;
    final c = context.colors;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.backgroundPrimary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: c.subtleBlueSurface,
                  child: Icon(Icons.photo_outlined, color: c.primary),
                ),
                title: Text('Photo', style: AppStyles.body14Bold(ctx)),
                subtitle: Text(
                  'Send an image from gallery',
                  style: AppStyles.body12Secondary(ctx),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage();
                },
              ),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: c.subtle(c.success),
                  child: Icon(Icons.insert_drive_file_outlined, color: c.success),
                ),
                title: Text('Document / File', style: AppStyles.body14Bold(ctx)),
                subtitle: Text(
                  'Share a PDF, zip, or project file',
                  style: AppStyles.body12Secondary(ctx),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickFile();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      setState(() => _uploading = true);
      final url = await ServiceLocator.get<CloudinaryService>()
          .uploadChatAttachment(
            bytes: bytes,
            fileName: picked.name,
            isImage: true,
          );
      if (!mounted) return;
      setState(() {
        _pendingAttachment = ChatAttachment(
          url: url,
          name: picked.name,
          type: 'image',
        );
        _uploading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _uploading = false);
      AppFeedback.show(
        context,
        message: 'Failed to upload photo.',
        type: AppFeedbackType.error,
      );
    }
  }

  Future<void> _pickFile() async {
    try {
      final file = await openFile();
      if (file == null) return;
      final bytes = await file.readAsBytes();
      setState(() => _uploading = true);
      final url = await ServiceLocator.get<CloudinaryService>()
          .uploadChatAttachment(
            bytes: bytes,
            fileName: file.name,
            isImage: false,
          );
      if (!mounted) return;
      setState(() {
        _pendingAttachment = ChatAttachment(
          url: url,
          name: file.name,
          type: 'file',
        );
        _uploading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _uploading = false);
      AppFeedback.show(
        context,
        message: 'Failed to upload file.',
        type: AppFeedbackType.error,
      );
    }
  }

  Future<void> _submit() async {
    final text = _ctrl.text.trim();
    final attachment = _pendingAttachment;
    if ((text.isEmpty && attachment == null) || _sending || _uploading) return;
    setState(() {
      _sending = true;
      _pendingAttachment = null;
    });
    _ctrl.clear();
    try {
      await widget.onSend(text, attachment: attachment);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final canSend =
        (_ctrl.text.trim().isNotEmpty || _pendingAttachment != null) &&
        !_sending &&
        !_uploading;

    final matches = _filteredMentions;

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (matches.isNotEmpty)
            Container(
              constraints: const BoxConstraints(maxHeight: 190),
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
              decoration: BoxDecoration(
                color: c.backgroundPrimary,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.border),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.ambientShadow,
                    blurRadius: 8,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 4),
                itemCount: matches.length,
                separatorBuilder: (_, _) => Divider(height: 1, color: c.border),
                itemBuilder: (context, i) {
                  final m = matches[i];
                  return ListTile(
                    dense: true,
                    visualDensity: VisualDensity.compact,
                    leading: CircleAvatar(
                      radius: 15,
                      backgroundColor: m.isEveryone
                          ? c.subtle(c.warning)
                          : c.subtleBlueSurface,
                      child: m.isEveryone
                          ? Icon(
                              Icons.campaign_outlined,
                              size: 16,
                              color: c.warning,
                            )
                          : Text(
                              m.label.isNotEmpty
                                  ? m.label[0].toUpperCase()
                                  : 'M',
                              style: AppStyles.caption10Bold(
                                context,
                                color: c.primary,
                              ),
                            ),
                    ),
                    title: Text(
                      m.isEveryone ? '@everyone' : m.label,
                      style: AppStyles.body13Bold(
                        context,
                        color: m.isEveryone ? c.warning : c.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      m.isEveryone
                          ? m.subtitle
                          : '@${m.handle}${m.subtitle.isNotEmpty ? ' • ${m.subtitle}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyles.body11Secondary(context),
                    ),
                    onTap: () => _insertMention(m),
                  );
                },
              ),
            ),
          if (widget.replyingTo != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(12, 4, 12, 0),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: c.backgroundPrimary,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.border),
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(width: 4, color: c.primary),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.replyingTo!.senderName.trim().isNotEmpty
                                  ? 'Replying to ${widget.replyingTo!.senderName}'
                                  : 'Replying to message',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppStyles.body12Bold(
                                context,
                                color: c.primary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.replyingTo!.text.isNotEmpty
                                  ? widget.replyingTo!.text
                                  : widget.replyingTo!.isImageAttachment
                                  ? '📷 Photo'
                                  : '📎 ${widget.replyingTo!.attachmentName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppStyles.body12Secondary(context),
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(Icons.close, size: 16, color: c.textSecondary),
                      onPressed: widget.onCancelReply,
                    ),
                  ],
                ),
              ),
            ),
          if (_uploading || _pendingAttachment != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(12, 4, 12, 0),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: c.backgroundPrimary,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.border),
              ),
              child: Row(
                children: [
                  if (_uploading) ...[
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Uploading attachment...',
                      style: AppStyles.body12Secondary(context),
                    ),
                  ] else if (_pendingAttachment != null) ...[
                    Icon(
                      _pendingAttachment!.isImage
                          ? Icons.photo_outlined
                          : Icons.insert_drive_file_outlined,
                      size: 18,
                      color: c.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _pendingAttachment!.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyles.body12Bold(context),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(Icons.close, size: 16, color: c.textSecondary),
                      onPressed: () =>
                          setState(() => _pendingAttachment = null),
                    ),
                  ],
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: c.backgroundPrimary,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: c.border),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.ambientShadow,
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _ctrl,
                            onChanged: (_) => setState(_updateMentionQuery),
                            keyboardType: TextInputType.multiline,
                            textInputAction: TextInputAction.newline,
                            minLines: 1,
                            maxLines: 5,
                            style: AppStyles.body14Primary(context),
                            decoration: InputDecoration(
                              hintText: widget.hintText,
                              hintStyle: AppStyles.body13Secondary(context),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 11,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Attach file or photo',
                          onPressed: _uploading ? null : _openAttachmentSheet,
                          icon: Icon(
                            Icons.attach_file_rounded,
                            size: 20,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: canSend ? c.primary : c.border,
                  shape: const CircleBorder(),
                  elevation: canSend ? 2 : 0,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: canSend ? _submit : null,
                    child: SizedBox(
                      width: 46,
                      height: 46,
                      child: _sending
                          ? Padding(
                              padding: const EdgeInsets.all(12),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: c.onPrimary,
                              ),
                            )
                          : Icon(
                              Icons.send_rounded,
                              size: 20,
                              color: canSend ? c.onPrimary : c.textSecondary,
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
