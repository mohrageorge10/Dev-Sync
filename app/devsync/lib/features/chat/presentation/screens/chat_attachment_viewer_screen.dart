import 'package:devsync/core/shared/feedback/app_feedback.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

// In-app viewer for chat images (pinch-to-zoom) and text/document files.
class ChatAttachmentViewerScreen extends StatefulWidget {
  const ChatAttachmentViewerScreen({
    super.key,
    required this.url,
    required this.fileName,
    required this.isImage,
  });

  final String url;
  final String fileName;
  final bool isImage;

  @override
  State<ChatAttachmentViewerScreen> createState() =>
      _ChatAttachmentViewerScreenState();
}

class _ChatAttachmentViewerScreenState
    extends State<ChatAttachmentViewerScreen> {
  String? _textContent;
  bool _loadingText = false;
  bool _textFailed = false;

  static const _textExtensions = {
    'txt',
    'md',
    'json',
    'yaml',
    'yml',
    'dart',
    'py',
    'js',
    'ts',
    'html',
    'css',
    'csv',
    'xml',
    'log',
  };

  bool get _isTextFile {
    final lower = widget.fileName.toLowerCase();
    final dot = lower.lastIndexOf('.');
    if (dot == -1) return false;
    return _textExtensions.contains(lower.substring(dot + 1));
  }

  @override
  void initState() {
    super.initState();
    if (!widget.isImage && _isTextFile) {
      _loadTextContent();
    }
  }

  Future<void> _loadTextContent() async {
    setState(() {
      _loadingText = true;
      _textFailed = false;
    });
    try {
      final res = await Dio().get<String>(
        widget.url,
        options: Options(responseType: ResponseType.plain),
      );
      if (!mounted) return;
      setState(() {
        _textContent = res.data ?? '';
        _loadingText = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingText = false;
        _textFailed = true;
      });
    }
  }

  Future<void> _openExternally() async {
    final uri = Uri.tryParse(widget.url.trim());
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      AppFeedback.show(
        context,
        message: 'Could not open file externally.',
        type: AppFeedbackType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (widget.isImage) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Text(
            widget.fileName.isNotEmpty ? widget.fileName : 'Photo',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'Open / Download',
              icon: const Icon(Icons.open_in_new_rounded, color: Colors.white),
              onPressed: _openExternally,
            ),
          ],
        ),
        body: Center(
          child: InteractiveViewer(
            minScale: 0.5,
            maxScale: 4.5,
            child: Image.network(
              widget.url,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                );
              },
              errorBuilder: (_, _, _) => const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.broken_image_outlined,
                    size: 48,
                    color: Colors.white54,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Unable to load image',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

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
        title: Text(
          widget.fileName.isNotEmpty ? widget.fileName : 'Attachment',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppStyles.title15Bold(context),
        ),
        actions: [
          IconButton(
            tooltip: 'Open / Download',
            icon: Icon(Icons.open_in_new_rounded, size: 20, color: c.primary),
            onPressed: _openExternally,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: c.border),
        ),
      ),
      body: _loadingText
          ? const Center(child: CircularProgressIndicator())
          : _isTextFile && !_textFailed && _textContent != null
          ? SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.backgroundPrimary,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.border),
                ),
                child: SelectableText(
                  _textContent!,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12.5,
                    height: 1.5,
                    color: c.textPrimary,
                  ),
                ),
              ),
            )
          : Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: c.subtleBlueSurface,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.insert_drive_file_outlined,
                        size: 34,
                        color: c.primary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      widget.fileName.isNotEmpty ? widget.fileName : 'File',
                      textAlign: TextAlign.center,
                      style: AppStyles.title16Bold(context),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tap below to download or open this file.',
                      textAlign: TextAlign.center,
                      style: AppStyles.body13Secondary(context),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      onPressed: _openExternally,
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: const Text('Open / Download File'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: c.primary,
                        foregroundColor: c.onPrimary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
