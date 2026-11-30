import 'package:devsync/core/animations/app_shimmer.dart';
import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/services/ai/n8n_ai_service.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/chat/data/models/chat_message.dart';
import 'package:devsync/features/subscription/presentation/cubit/subscription_cubit.dart';
import 'package:flutter/material.dart';

// Opens a bottom sheet summarizing unread messages in a team or community chat.
Future<void> showAiChatSummarySheet(
  BuildContext context, {
  required String roomName,
  required List<ChatMessage> unreadMessages,
}) async {
  if (ServiceLocator.isRegistered<SubscriptionCubit>()) {
    final allowed = await ServiceLocator.get<SubscriptionCubit>()
        .guardAiFeature(context, featureName: 'AI Chat Summary');
    if (!allowed || !context.mounted) return;
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AiChatSummarySheet(
      roomName: roomName,
      unreadMessages: unreadMessages,
    ),
  );
}

class _AiChatSummarySheet extends StatefulWidget {
  const _AiChatSummarySheet({
    required this.roomName,
    required this.unreadMessages,
  });

  final String roomName;
  final List<ChatMessage> unreadMessages;

  @override
  State<_AiChatSummarySheet> createState() => _AiChatSummarySheetState();
}

class _AiChatSummarySheetState extends State<_AiChatSummarySheet> {
  bool _loading = true;
  AiChatSummary? _summary;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final payload = [
      for (final m in widget.unreadMessages)
        if (!m.isDeleted && m.text.trim().isNotEmpty)
          {'sender': m.senderName, 'text': m.text.trim()},
    ];
    final result = await ServiceLocator.get<N8nAiService>()
        .summarizeUnreadMessages(roomName: widget.roomName, messages: payload);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _summary = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return DraggableScrollableSheet(
      initialChildSize: 0.56,
      minChildSize: 0.38,
      maxChildSize: 0.85,
      expand: false,
      builder: (_, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: c.backgroundPrimary,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: c.border),
        ),
        child: ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: c.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: c.subtleBlueSurface,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: c.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Unread Summary',
                            style: AppStyles.title15Bold(context),
                          ),
                          if (_summary != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: c.subtleBlueSurface,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _summary!.fromN8n ? 'n8n AI' : 'Smart',
                                style: AppStyles.caption10Bold(
                                  context,
                                  color: c.primary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        '${widget.unreadMessages.length} unread messages in ${widget.roomName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyles.body12Secondary(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_loading)
              const ProjectCardShimmer()
            else if (_summary != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.border),
                ),
                child: Text(
                  _summary!.summary,
                  style: AppStyles.body13Primary(context),
                ),
              ),
              if (_summary!.keyPoints.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text('Key Points', style: AppStyles.body13Bold(context)),
                const SizedBox(height: 6),
                for (final pt in _summary!.keyPoints)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text(
                      '• $pt',
                      style: AppStyles.body12Secondary(context),
                    ),
                  ),
              ],
              if (_summary!.actionItems.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Action Items', style: AppStyles.body13Bold(context)),
                const SizedBox(height: 6),
                for (final item in _summary!.actionItems)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: 15,
                          color: c.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            item,
                            style: AppStyles.body12Primary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
