import 'package:devsync/core/animations/app_page_route.dart';
import 'package:devsync/core/shared/feedback/app_feedback.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/chat/data/models/chat_message.dart';
import 'package:devsync/features/chat/presentation/screens/chat_attachment_viewer_screen.dart';
import 'package:devsync/features/profile/presentation/screens/cv_viewer_screen.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

// Media & Files gallery screen for a chat room with in-app preview and 1-tap download.
class ChatMediaGalleryScreen extends StatelessWidget {
  const ChatMediaGalleryScreen({
    super.key,
    required this.title,
    required this.messagesStream,
  });

  final String title;
  final Stream<List<ChatMessage>> messagesStream;

  Future<void> _downloadUrl(BuildContext context, String rawUrl) async {
    var target = rawUrl.trim();
    if (target.isEmpty) return;
    // Ask Cloudinary to send Content-Disposition: attachment when downloading.
    if (target.contains('res.cloudinary.com') &&
        target.contains('/upload/') &&
        !target.contains('/upload/fl_attachment/')) {
      target = target.replaceFirst('/upload/', '/upload/fl_attachment/');
    }
    final uri = Uri.tryParse(target);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      AppFeedback.show(
        context,
        message: 'Could not start download.',
        type: AppFeedbackType.error,
      );
    }
  }

  void _openItem(BuildContext context, ChatMessage msg) {
    final name = msg.attachmentName.trim();
    final isPdf =
        !msg.isImageAttachment &&
        (name.toLowerCase().endsWith('.pdf') ||
            msg.attachmentUrl.toLowerCase().contains('.pdf'));
    if (isPdf) {
      Navigator.of(context).push(
        AppPageRoute(
          builder: (_) => CvViewerScreen(
            title: name.isNotEmpty ? name : 'Document.pdf',
            url: msg.attachmentUrl,
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      AppPageRoute(
        builder: (_) => ChatAttachmentViewerScreen(
          url: msg.attachmentUrl,
          fileName: name,
          isImage: msg.isImageAttachment,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: c.surface,
        appBar: AppBar(
          backgroundColor: c.backgroundPrimary,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, size: 20, color: c.textPrimary),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text('$title • Media & Files', style: AppStyles.title15Bold(context)),
          bottom: TabBar(
            labelColor: c.primary,
            unselectedLabelColor: c.textSecondary,
            indicatorColor: c.primary,
            dividerColor: c.border,
            labelStyle: AppStyles.body13Bold(context),
            tabs: const [
              Tab(text: 'Photos'),
              Tab(text: 'Files & Docs'),
            ],
          ),
        ),
        body: StreamBuilder<List<ChatMessage>>(
          stream: messagesStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final all = (snapshot.data ?? const <ChatMessage>[])
                .where((m) => !m.isDeleted && m.hasAttachment)
                .toList()
                .reversed
                .toList();
            final photos = all.where((m) => m.isImageAttachment).toList();
            final files = all.where((m) => !m.isImageAttachment).toList();

            return TabBarView(
              children: [
                photos.isEmpty
                    ? _EmptyMedia(
                        icon: Icons.photo_library_outlined,
                        label: 'No photos shared yet',
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(12),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                            ),
                        itemCount: photos.length,
                        itemBuilder: (context, i) {
                          final msg = photos[i];
                          return Stack(
                            fit: StackFit.expand,
                            children: [
                              GestureDetector(
                                onTap: () => _openItem(context, msg),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.network(
                                    msg.attachmentUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Container(
                                      color: c.backgroundPrimary,
                                      child: Icon(
                                        Icons.broken_image_outlined,
                                        color: c.textSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 6,
                                bottom: 6,
                                child: InkWell(
                                  onTap: () => _downloadUrl(
                                    context,
                                    msg.attachmentUrl,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.6),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.download_rounded,
                                      size: 15,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                files.isEmpty
                    ? _EmptyMedia(
                        icon: Icons.folder_open_outlined,
                        label: 'No files shared yet',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(14),
                        itemCount: files.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final msg = files[i];
                          return Material(
                            color: c.backgroundPrimary,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => _openItem(context, msg),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: c.border),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: c.subtleBlueSurface,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        Icons.insert_drive_file_outlined,
                                        color: c.primary,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            msg.attachmentName.isNotEmpty
                                                ? msg.attachmentName
                                                : 'Attachment',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppStyles.body13Bold(context),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Shared by ${msg.senderName}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppStyles.body11Secondary(
                                              context,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Download',
                                      onPressed: () => _downloadUrl(
                                        context,
                                        msg.attachmentUrl,
                                      ),
                                      icon: Icon(
                                        Icons.download_rounded,
                                        size: 20,
                                        color: c.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EmptyMedia extends StatelessWidget {
  const _EmptyMedia({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 42, color: c.textSecondary),
          const SizedBox(height: 10),
          Text(label, style: AppStyles.body14Secondary(context)),
        ],
      ),
    );
  }
}
