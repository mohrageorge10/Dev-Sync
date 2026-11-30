import 'package:devsync/core/animations/app_page_route.dart';
import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/shared/feedback/app_feedback.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/chat/presentation/screens/direct_chat_screen.dart';
import 'package:devsync/features/community/data/models/track_community.dart';
import 'package:devsync/features/discover_project/data/repositories/discover_repository.dart';
import 'package:devsync/features/discover_project/presentation/screens/public_profile_screen.dart';
import 'package:flutter/material.dart';

// Opens a bottom sheet listing community members with profile and DM actions.
Future<void> showCommunityMembersSheet(
  BuildContext context, {
  required TrackCommunity community,
  required List<CommunityMember> members,
  required String currentUserId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CommunityMembersSheet(
      community: community,
      members: members,
      currentUserId: currentUserId,
    ),
  );
}

class _CommunityMembersSheet extends StatefulWidget {
  const _CommunityMembersSheet({
    required this.community,
    required this.members,
    required this.currentUserId,
  });

  final TrackCommunity community;
  final List<CommunityMember> members;
  final String currentUserId;

  @override
  State<_CommunityMembersSheet> createState() => _CommunityMembersSheetState();
}

class _CommunityMembersSheetState extends State<_CommunityMembersSheet> {
  String _query = '';
  String? _loadingProfileId;

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'D';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  Future<void> _openProfile(CommunityMember member) async {
    if (_loadingProfileId != null) return;
    setState(() => _loadingProfileId = member.id);
    try {
      final dev = await ServiceLocator.get<DiscoverRepository>()
          .fetchDeveloperById(member.id);
      if (!mounted) return;
      setState(() => _loadingProfileId = null);
      if (dev == null) {
        AppFeedback.show(
          context,
          message: 'Profile is unavailable right now.',
          type: AppFeedbackType.info,
        );
        return;
      }
      final nav = Navigator.of(context);
      nav.pop();
      nav.push(AppPageRoute(builder: (_) => PublicProfileScreen(developer: dev)));
    } catch (_) {
      if (mounted) setState(() => _loadingProfileId = null);
    }
  }

  void _openDirectChat(CommunityMember member) {
    final nav = Navigator.of(context);
    nav.pop();
    nav.push(
      AppPageRoute(
        builder: (_) => DirectChatScreen(
          peerId: member.id,
          peerName: member.name,
          peerTrack: member.track,
          peerPhotoUrl: member.photoUrl,
          peerHandle: member.handle,
          peerIsOnline: member.isOnline,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final onlineCount = widget.members.where((m) => m.isOnline).length;
    final q = _query.trim().toLowerCase();
    final filtered = widget.members.where((m) {
      if (q.isEmpty) return true;
      return m.name.toLowerCase().contains(q) ||
          m.handle.toLowerCase().contains(q) ||
          m.track.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) {
        if (a.isOnline != b.isOnline) return a.isOnline ? -1 : 1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

    return DraggableScrollableSheet(
      initialChildSize: 0.62,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (_, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: c.backgroundPrimary,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: c.border),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: c.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: widget.community.accentColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      widget.community.icon,
                      color: widget.community.accentColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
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
                          '${widget.members.length} developers • $onlineCount online',
                          style: AppStyles.body12Secondary(context).copyWith(
                            color: onlineCount > 0 ? c.success : c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (widget.members.length > 4)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  style: AppStyles.body13Primary(context),
                  decoration: InputDecoration(
                    hintText: 'Search members...',
                    hintStyle: AppStyles.body13Secondary(context),
                    prefixIcon: Icon(Icons.search, size: 18, color: c.textSecondary),
                    isDense: true,
                    filled: true,
                    fillColor: c.surface,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: c.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: c.border),
                    ),
                  ),
                ),
              ),
            Divider(height: 1, color: c.border),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        'No members found',
                        style: AppStyles.body13Secondary(context),
                      ),
                    )
                  : ListView.separated(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final m = filtered[i];
                        final isMe = m.id == widget.currentUserId;
                        final isLoading = _loadingProfileId == m.id;
                        final handle = m.handle.startsWith('@')
                            ? m.handle
                            : (m.handle.isNotEmpty ? '@${m.handle}' : '');

                        return Material(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _openProfile(m),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: c.border),
                              ),
                              child: Row(
                                children: [
                                  Stack(
                                    children: [
                                      CircleAvatar(
                                        radius: 20,
                                        backgroundColor: c.subtleBlueSurface,
                                        backgroundImage: m.photoUrl.isNotEmpty
                                            ? NetworkImage(m.photoUrl)
                                            : null,
                                        child: m.photoUrl.isEmpty
                                            ? Text(
                                                _initials(m.name),
                                                style: AppStyles.body12Bold(
                                                  context,
                                                  color: c.primary,
                                                ),
                                              )
                                            : null,
                                      ),
                                      if (m.isOnline)
                                        Positioned(
                                          right: 0,
                                          bottom: 0,
                                          child: Container(
                                            width: 11,
                                            height: 11,
                                            decoration: BoxDecoration(
                                              color: c.success,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: c.surface,
                                                width: 1.8,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                m.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppStyles.body14Bold(
                                                  context,
                                                ),
                                              ),
                                            ),
                                            if (isMe) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: c.subtleBlueSurface,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  'You',
                                                  style:
                                                      AppStyles.caption10Bold(
                                                        context,
                                                        color: c.primary,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          [handle, m.track]
                                              .where((s) => s.isNotEmpty)
                                              .join(' • '),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppStyles.body11Secondary(
                                            context,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isLoading)
                                    const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  else ...[
                                    IconButton(
                                      tooltip: 'View Profile',
                                      visualDensity: VisualDensity.compact,
                                      icon: Icon(
                                        Icons.person_outline_rounded,
                                        size: 20,
                                        color: c.textSecondary,
                                      ),
                                      onPressed: () => _openProfile(m),
                                    ),
                                    if (!isMe)
                                      IconButton(
                                        tooltip: 'Send Message',
                                        visualDensity: VisualDensity.compact,
                                        icon: Icon(
                                          Icons.chat_bubble_outline_rounded,
                                          size: 19,
                                          color: c.primary,
                                        ),
                                        onPressed: () => _openDirectChat(m),
                                      ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
