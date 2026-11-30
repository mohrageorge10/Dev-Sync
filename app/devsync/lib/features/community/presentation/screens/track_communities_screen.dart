import 'package:devsync/core/animations/app_page_route.dart';
import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/shared/app_bar/custom_app_bar.dart';
import 'package:devsync/core/shared/feedback/app_feedback.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/chat/presentation/widgets/chat_wallpaper_background.dart';
import 'package:devsync/features/community/data/models/track_community.dart';
import 'package:devsync/features/community/data/repositories/community_repository.dart';
import 'package:devsync/features/community/presentation/screens/community_chat_screen.dart';
import 'package:devsync/features/community/presentation/widgets/community_cards.dart';
import 'package:flutter/material.dart';

// Hub screen for developer Track Communities (auto-joined primary track + search/join other tracks).
class TrackCommunitiesScreen extends StatefulWidget {
  const TrackCommunitiesScreen({super.key});

  @override
  State<TrackCommunitiesScreen> createState() => _TrackCommunitiesScreenState();
}

class _TrackCommunitiesScreenState extends State<TrackCommunitiesScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  late final CommunityRepository _repo;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _repo = ServiceLocator.get<CommunityRepository>();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openCommunity(
    TrackCommunity community, {
    required bool isPrimary,
    required bool isJoined,
  }) {
    Navigator.of(context).push(
      AppPageRoute(
        builder: (_) => CommunityChatScreen(
          community: community,
          isPrimaryTrack: isPrimary,
          initiallyJoined: isJoined,
        ),
      ),
    );
  }

  Future<void> _toggleJoin(
    TrackCommunity community, {
    required bool isJoined,
  }) async {
    if (isJoined) {
      await _repo.leaveCommunity(community.id);
      if (mounted) {
        AppFeedback.show(
          context,
          message: 'Left ${community.name}',
          type: AppFeedbackType.info,
        );
      }
    } else {
      await _repo.joinCommunity(community.id);
      if (mounted) {
        AppFeedback.show(
          context,
          message: 'Joined ${community.name}!',
          type: AppFeedbackType.success,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.surface,
      appBar: CustomAppBar(
        title: 'Communities',
        showActions: false,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: 20, color: c.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ChatWallpaperBackground(
        child: StreamBuilder<({String primaryTrackId, Set<String> joinedExtraIds})>(
          stream: _repo.watchMyCommunityProfile(),
          builder: (context, snapshot) {
            final profile = snapshot.data ??
                (primaryTrackId: 'mobile', joinedExtraIds: <String>{});
            final primary = TrackCommunity.byId(profile.primaryTrackId);
            final joinedExtras = TrackCommunity.all
                .where((t) => profile.joinedExtraIds.contains(t.id))
                .toList();
            final otherTracks = TrackCommunity.all
                .where(
                  (t) =>
                      t.id != primary.id &&
                      !profile.joinedExtraIds.contains(t.id),
                )
                .toList();

            final searching = _query.trim().isNotEmpty;
            final filteredAll = searching
                ? TrackCommunity.all
                      .where((t) => t.matchesQuery(_query))
                      .toList()
                : const <TrackCommunity>[];

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                // Search field to discover and join any other track community.
                Container(
                  decoration: BoxDecoration(
                    color: c.backgroundPrimary,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: c.border),
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    style: AppStyles.body14Primary(context),
                    decoration: InputDecoration(
                      hintText: 'Search tracks (e.g. UI/UX, Backend, AI, Flutter)...',
                      hintStyle: AppStyles.body13Secondary(context),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: c.textSecondary,
                      ),
                      suffixIcon: searching
                          ? IconButton(
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: c.textSecondary,
                              ),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                if (searching) ...[
                  _SectionLabel('SEARCH RESULTS (${filteredAll.length})'),
                  if (filteredAll.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text(
                          'No track community matches "$_query"',
                          style: AppStyles.body13Secondary(context),
                        ),
                      ),
                    )
                  else
                    for (final community in filteredAll) ...[
                      CommunityCard(
                        repo: _repo,
                        community: community,
                        isPrimary: community.id == primary.id,
                        isJoined:
                            community.id == primary.id ||
                            profile.joinedExtraIds.contains(community.id),
                        onTap: () => _openCommunity(
                          community,
                          isPrimary: community.id == primary.id,
                          isJoined:
                              community.id == primary.id ||
                              profile.joinedExtraIds.contains(community.id),
                        ),
                        onToggleJoin: community.id == primary.id
                            ? null
                            : () => _toggleJoin(
                                  community,
                                  isJoined: profile.joinedExtraIds.contains(
                                    community.id,
                                  ),
                                ),
                      ),
                      const SizedBox(height: 10),
                    ],
                ] else ...[
                  const _SectionLabel('YOUR PRIMARY TRACK'),
                  PrimaryCommunityBanner(
                    repo: _repo,
                    community: primary,
                    onTap: () => _openCommunity(
                      primary,
                      isPrimary: true,
                      isJoined: true,
                    ),
                  ),
                  if (joinedExtras.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const _SectionLabel('JOINED COMMUNITIES'),
                    for (final community in joinedExtras) ...[
                      CommunityCard(
                        repo: _repo,
                        community: community,
                        isPrimary: false,
                        isJoined: true,
                        onTap: () => _openCommunity(
                          community,
                          isPrimary: false,
                          isJoined: true,
                        ),
                        onToggleJoin: () =>
                            _toggleJoin(community, isJoined: true),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                  const SizedBox(height: 20),
                  const _SectionLabel('EXPLORE OTHER TRACKS'),
                  for (final community in otherTracks) ...[
                    CommunityCard(
                      repo: _repo,
                      community: community,
                      isPrimary: false,
                      isJoined: false,
                      onTap: () => _openCommunity(
                        community,
                        isPrimary: false,
                        isJoined: false,
                      ),
                      onToggleJoin: () =>
                          _toggleJoin(community, isJoined: false),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        text,
        style: AppStyles.body11Bold(
          context,
          color: c.textSecondary,
        ).copyWith(letterSpacing: 0.8),
      ),
    );
  }
}
