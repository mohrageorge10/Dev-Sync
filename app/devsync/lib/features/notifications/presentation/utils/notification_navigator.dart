import 'package:devsync/core/animations/app_page_route.dart';
import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/routing/app_router.dart';
import 'package:devsync/core/routing/app_routes.dart';
import 'package:devsync/core/services/firebase/firebase_auth_service.dart';
import 'package:devsync/core/services/firebase/firebase_constants.dart';
import 'package:devsync/core/services/firebase/firestore_service.dart';
import 'package:devsync/features/chat/data/repositories/chat_repository.dart';
import 'package:devsync/features/chat/presentation/screens/direct_chat_screen.dart';
import 'package:devsync/features/community/data/models/track_community.dart';
import 'package:devsync/features/community/presentation/screens/community_chat_screen.dart';
import 'package:devsync/features/my_projects/presentation/cubit/my_projects_cubit.dart';
import 'package:devsync/features/my_projects/presentation/screens/incoming_requests_screen.dart';
import 'package:devsync/features/my_projects/presentation/screens/invitation_details_screen.dart';
import 'package:devsync/features/my_teams/data/app_state.dart';
import 'package:devsync/features/my_teams/presentation/screens/task_board_screen.dart';
import 'package:devsync/features/notifications/data/models/app_notification.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// Routes any notification tap straight to the exact chat, invitation, team, task board, or community.
class NotificationNavigator {
  NotificationNavigator._();

  static String encodePayload({
    required String type,
    required String targetId,
    required String targetRoute,
  }) => '$type|$targetId|$targetRoute';

  // Open destination from a serialized payload (used by Local & FCM push taps).
  static Future<void> openFromPayload(
    NavigatorState? nav,
    String? rawPayload,
  ) async {
    final ctx = nav?.context;
    if (ctx == null || !ctx.mounted) return;
    final raw = (rawPayload ?? '').trim();
    if (raw.isEmpty) {
      nav?.pushNamed(AppRoutes.notifications);
      return;
    }
    if (raw.startsWith('/')) {
      nav?.pushNamed(raw);
      return;
    }
    final parts = raw.split('|');
    final typeName = parts.isNotEmpty ? parts[0] : '';
    final targetId = parts.length > 1 ? parts[1] : '';
    final fallbackRoute = parts.length > 2 ? parts[2] : AppRoutes.notifications;
    final type = AppNotificationType.values.firstWhere(
      (t) => t.name == typeName,
      orElse: () => AppNotificationType.directMessage,
    );
    await open(
      ctx,
      type: type,
      targetId: targetId,
      fallbackRoute: fallbackRoute,
    );
  }

  // Open destination directly from an in-app AppNotification model.
  static Future<void> openNotification(
    BuildContext context,
    AppNotification item,
  ) => open(
    context,
    type: item.type,
    targetId: item.targetId,
    fallbackRoute: item.targetRoute,
    senderName: item.senderName,
  );

  static Future<void> open(
    BuildContext context, {
    required AppNotificationType type,
    required String targetId,
    String fallbackRoute = '',
    String senderName = '',
  }) async {
    final nav = Navigator.of(context);
    final id = targetId.trim();

    switch (type) {
      case AppNotificationType.directMessage:
        if (await _openDirectChat(nav, id, senderName)) return;
        nav.pushNamed(AppRoutes.messagesInbox);
        return;

      case AppNotificationType.invitation:
        if (await _openInvitation(nav, id)) return;
        nav.pushNamed(AppRoutes.myProjects);
        return;

      case AppNotificationType.joinRequest:
        if (id.isNotEmpty && ServiceLocator.isRegistered<MyProjectsCubit>()) {
          final cubit = ServiceLocator.get<MyProjectsCubit>();
          nav.push(
            AppPageRoute(
              builder: (_) => BlocProvider.value(
                value: cubit,
                child: IncomingRequestsScreen(projectId: id),
              ),
            ),
          );
          return;
        }
        nav.pushNamed(AppRoutes.myProjects);
        return;

      case AppNotificationType.taskAssigned:
      case AppNotificationType.taskReviewed:
        if (await _openTaskBoard(nav, id)) return;
        nav.pushNamed(AppRoutes.myTeams);
        return;

      case AppNotificationType.requestAccepted:
      case AppNotificationType.mention:
        if (await _openTeamWorkspace(context, id)) return;
        nav.pushNamed(AppRoutes.myTeams);
        return;

      case AppNotificationType.community:
        if (id.isNotEmpty) {
          final community = TrackCommunity.byId(id);
          nav.push(
            AppPageRoute(
              builder: (_) => CommunityChatScreen(
                community: community,
                isPrimaryTrack: false,
                initiallyJoined: true,
              ),
            ),
          );
          return;
        }
        nav.pushNamed(AppRoutes.trackCommunities);
        return;
    }
  }

  static Future<bool> _openDirectChat(
    NavigatorState nav,
    String chatId,
    String senderName,
  ) async {
    if (chatId.isEmpty) return false;
    final repo = ServiceLocator.get<ChatRepository>();
    final match = repo.lastDirectChats
        .where((t) => t.chatId == chatId)
        .firstOrNull;
    if (match != null) {
      nav.push(
        AppPageRoute(
          builder: (_) => DirectChatScreen(
            peerId: match.peerId,
            peerName: match.peerName,
            peerTrack: match.peerTrack,
            peerPhotoUrl: match.peerPhotoUrl,
            peerHandle: match.peerHandle,
          ),
        ),
      );
      return true;
    }

    // Derive peer UID from sorted chatId (uidA_uidB) if inbox cache isn't warm yet.
    final myUid = ServiceLocator.get<FirebaseAuthService>().currentUserId ?? '';
    final parts = chatId.split('_');
    final peerId = parts.firstWhere((p) => p.isNotEmpty && p != myUid, orElse: () => '');
    if (peerId.isEmpty) return false;

    String peerName = senderName.isNotEmpty ? senderName : 'Developer';
    String peerTrack = '';
    String peerPhoto = '';
    try {
      final doc = await ServiceLocator.get<FirestoreService>().getDocument(
        collectionPath: FirebaseConstants.usersCollection,
        docId: peerId,
      );
      if (doc != null) {
        peerName = (doc[FirebaseConstants.fieldName] ?? peerName).toString();
        peerTrack = (doc[FirebaseConstants.fieldTrack] ?? '').toString();
        peerPhoto = (doc[FirebaseConstants.fieldPhotoUrl] ?? '').toString();
      }
    } catch (_) {}

    nav.push(
      AppPageRoute(
        builder: (_) => DirectChatScreen(
          peerId: peerId,
          peerName: peerName,
          peerTrack: peerTrack,
          peerPhotoUrl: peerPhoto,
        ),
      ),
    );
    return true;
  }

  static Future<bool> _openInvitation(
    NavigatorState nav,
    String projectId,
  ) async {
    if (projectId.isEmpty || !ServiceLocator.isRegistered<MyProjectsCubit>()) {
      return false;
    }
    final cubit = ServiceLocator.get<MyProjectsCubit>();
    if (cubit.state is! MyProjectsLoaded) {
      await cubit.loadData();
    }
    final st = cubit.state;
    if (st is! MyProjectsLoaded) return false;
    final inv = st.invitations
        .where((i) => i.projectId == projectId || i.id == projectId)
        .firstOrNull;
    if (inv == null) return false;
    nav.push(
      AppPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: InvitationDetailsScreen(invitation: inv),
        ),
      ),
    );
    return true;
  }

  static Future<bool> _openTaskBoard(NavigatorState nav, String teamId) async {
    if (teamId.isEmpty || !ServiceLocator.isRegistered<TeamsController>()) {
      return false;
    }
    final ctrl = ServiceLocator.get<TeamsController>();
    if (ctrl.findTeamById(teamId) == null) {
      await ctrl.loadData();
    }
    if (ctrl.findTeamById(teamId) == null) return false;
    nav.push(
      AppPageRoute(
        builder: (_) => TeamsScope(
          controller: ctrl,
          child: TaskBoardScreen(teamId: teamId),
        ),
      ),
    );
    return true;
  }

  static Future<bool> _openTeamWorkspace(
    BuildContext context,
    String teamId,
  ) async {
    if (teamId.isEmpty || !ServiceLocator.isRegistered<TeamsController>()) {
      return false;
    }
    final ctrl = ServiceLocator.get<TeamsController>();
    var team = ctrl.findTeamById(teamId);
    if (team == null) {
      await ctrl.loadData();
      team = ctrl.findTeamById(teamId);
    }
    if (team == null || !context.mounted) return false;
    AppRouter.toWorkspace(context, team);
    return true;
  }
}
