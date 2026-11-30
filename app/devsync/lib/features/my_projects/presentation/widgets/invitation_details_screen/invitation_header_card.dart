import 'package:devsync/core/animations/app_page_route.dart';
import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/chat/presentation/screens/direct_chat_screen.dart';
import 'package:devsync/features/discover_project/data/repositories/discover_repository.dart';
import 'package:devsync/features/discover_project/presentation/screens/public_profile_screen.dart';
import 'package:flutter/material.dart';
import '../../../data/models/invitation_model.dart';
import '../section_card.dart';
import '../user_avatar.dart';

// Header card displaying project title, description, inviter profile, and personal note.
class InvitationHeaderCard extends StatelessWidget {
  const InvitationHeaderCard({super.key, required this.invitation});

  final InvitationModel invitation;

  Future<void> _openInviterProfile(BuildContext context) async {
    if (invitation.ownerId.isEmpty) return;
    final dev = await ServiceLocator.get<DiscoverRepository>()
        .fetchDeveloperById(invitation.ownerId);
    if (dev == null || !context.mounted) return;
    Navigator.of(context).push(
      AppPageRoute(builder: (_) => PublicProfileScreen(developer: dev)),
    );
  }

  void _messageInviter(BuildContext context) {
    if (invitation.ownerId.isEmpty) return;
    Navigator.of(context).push(
      AppPageRoute(
        builder: (_) => DirectChatScreen(
          peerId: invitation.ownerId,
          peerName: invitation.ownerName,
          peerTrack: invitation.ownerRole,
          peerPhotoUrl: invitation.ownerPhotoUrl,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  invitation.projectName,
                  style: AppStyles.h20(context),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: c.subtleBlueSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${invitation.membersCount}/${invitation.totalSeats} members',
                  style: AppStyles.caption10Bold(context, color: c.primary),
                ),
              ),
            ],
          ),
          if (invitation.projectDescription.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              invitation.projectDescription,
              style: AppStyles.body13Secondary(context),
            ),
          ],
          const SizedBox(height: 12),
          Divider(height: 1, color: c.border),
          const SizedBox(height: 10),
          Text('Invited by', style: AppStyles.caption10Secondary(context)),
          const SizedBox(height: 6),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: invitation.ownerId.isNotEmpty
                ? () => _openInviterProfile(context)
                : null,
            child: Row(
              children: [
                if (invitation.ownerPhotoUrl.isNotEmpty)
                  CircleAvatar(
                    radius: 19,
                    backgroundImage: NetworkImage(invitation.ownerPhotoUrl),
                  )
                else
                  UserAvatar(name: invitation.ownerName, radius: 19),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        invitation.ownerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyles.body13Bold(context),
                      ),
                      Text(
                        invitation.ownerRole,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyles.body11Secondary(context),
                      ),
                    ],
                  ),
                ),
                if (invitation.ownerId.isNotEmpty)
                  IconButton(
                    tooltip: 'Message inviter',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 19,
                      color: c.primary,
                    ),
                    onPressed: () => _messageInviter(context),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: c.border),
            ),
            child: Text(
              '"${invitation.note}"',
              style: AppStyles.body13Secondary(
                context,
              ).copyWith(fontStyle: FontStyle.italic),
            ),
          ),
        ],
      ),
    );
  }
}
