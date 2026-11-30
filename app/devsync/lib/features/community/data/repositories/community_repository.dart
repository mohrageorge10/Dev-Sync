import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/routing/app_routes.dart';
import 'package:devsync/core/services/firebase/firebase_auth_service.dart';
import 'package:devsync/core/services/firebase/firebase_constants.dart';
import 'package:devsync/core/services/firebase/firestore_service.dart';
import 'package:devsync/core/services/firebase/presence_service.dart';
import 'package:devsync/features/chat/data/models/chat_message.dart';
import 'package:devsync/features/community/data/models/track_community.dart';
import 'package:devsync/features/notifications/data/models/app_notification.dart';
import 'package:devsync/features/notifications/data/repositories/notifications_repository.dart';

// Real-time Firestore repository for Track Communities (membership, roster & chat).
class CommunityRepository {
  CommunityRepository({
    required FirestoreService firestoreService,
    required FirebaseAuthService authService,
  }) : _firestore = firestoreService,
       _auth = authService;

  static const communitiesCollection = 'communities';
  static const messagesSubcollection = 'messages';
  static const fieldJoinedCommunities = 'joinedCommunities';

  final FirestoreService _firestore;
  final FirebaseAuthService _auth;

  String? get currentUserId => _auth.currentUserId;

  String _messagesPath(String trackId) =>
      '$communitiesCollection/$trackId/$messagesSubcollection';

  // Real-time stream of the current user's primary track ID and extra joined community IDs.
  Stream<({String primaryTrackId, Set<String> joinedExtraIds})>
  watchMyCommunityProfile() {
    final uid = _auth.currentUserId;
    if (uid == null) {
      return Stream.value((primaryTrackId: 'mobile', joinedExtraIds: <String>{}));
    }
    return _firestore
        .documentStream(
          collectionPath: FirebaseConstants.usersCollection,
          docId: uid,
        )
        .map((doc) {
          final rawTrack = (doc?[FirebaseConstants.fieldTrack] ?? '').toString();
          final primaryId = TrackCommunity.fromTrackName(rawTrack).id;
          final rawJoined = doc?[fieldJoinedCommunities];
          final extras = <String>{
            if (rawJoined is Iterable)
              for (final e in rawJoined)
                if (e.toString().trim().isNotEmpty &&
                    e.toString().trim() != primaryId)
                  e.toString().trim(),
          };
          return (primaryTrackId: primaryId, joinedExtraIds: extras);
        });
  }

  // Join an additional track community.
  Future<void> joinCommunity(String trackId) async {
    final uid = _auth.currentUserId;
    if (uid == null || trackId.isEmpty) return;
    await _firestore.setDocument(
      collectionPath: FirebaseConstants.usersCollection,
      docId: uid,
      data: {
        fieldJoinedCommunities: FieldValue.arrayUnion([trackId]),
      },
      merge: true,
    );
  }

  // Leave an additional track community (primary track stays auto-joined).
  Future<void> leaveCommunity(String trackId) async {
    final uid = _auth.currentUserId;
    if (uid == null || trackId.isEmpty) return;
    await _firestore.setDocument(
      collectionPath: FirebaseConstants.usersCollection,
      docId: uid,
      data: {
        fieldJoinedCommunities: FieldValue.arrayRemove([trackId]),
      },
      merge: true,
    );
  }

  // Real-time stream of all members belonging to a track community (primary or joined).
  Stream<List<CommunityMember>> watchCommunityMembers(String trackId) {
    return _firestore
        .collectionStream(collectionPath: FirebaseConstants.usersCollection)
        .map((docs) {
          final members = <CommunityMember>[];
          for (final d in docs) {
            final uid = (d['id'] ?? d[FirebaseConstants.fieldUid] ?? '').toString();
            if (uid.isEmpty) continue;
            final primaryId = TrackCommunity.fromTrackName(
              (d[FirebaseConstants.fieldTrack] ?? '').toString(),
            ).id;
            final rawJoined = d[fieldJoinedCommunities];
            final joined = rawJoined is Iterable
                ? rawJoined.map((e) => e.toString()).toSet()
                : const <String>{};
            if (primaryId != trackId && !joined.contains(trackId)) continue;

            final name = (d[FirebaseConstants.fieldName] ?? 'Developer').toString();
            final rawUser = (d['username'] ??
                    d[FirebaseConstants.fieldPublicId] ??
                    name.toLowerCase().replaceAll(' ', ''))
                .toString();
            final handle = rawUser.startsWith('@') ? rawUser : '@$rawUser';
            final rawLastSeen = d['lastSeen'];
            DateTime? lastSeen;
            if (rawLastSeen is Timestamp) {
              lastSeen = rawLastSeen.toDate();
            } else if (rawLastSeen is String) {
              lastSeen = DateTime.tryParse(rawLastSeen);
            }
            final online = PresenceService.isRecentlyOnline(
              d['isOnline'] == true,
              lastSeen,
            );
            members.add(
              CommunityMember(
                id: uid,
                name: name,
                handle: handle,
                track: TrackCommunity.fromTrackName(
                  (d[FirebaseConstants.fieldTrack] ?? '').toString(),
                ).shortLabel,
                photoUrl: (d[FirebaseConstants.fieldPhotoUrl] ?? '').toString(),
                isOnline: online,
              ),
            );
          }
          return members;
        });
  }

  // Real-time stream of messages in a track community (sorted client-side).
  Stream<List<ChatMessage>> watchCommunityMessages(String trackId) {
    return _firestore
        .collectionStream(collectionPath: _messagesPath(trackId))
        .map((docs) {
          final list = docs.map(ChatMessage.fromFirestore).toList();
          list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
          return list;
        });
  }

  Future<({String name, String track, String photoUrl})> _currentUserSnapshot(
    String uid,
  ) async {
    try {
      final doc = await _firestore.getDocument(
        collectionPath: FirebaseConstants.usersCollection,
        docId: uid,
      );
      if (doc != null) {
        return (
          name: (doc[FirebaseConstants.fieldName] ??
                  _auth.currentUser?.displayName ??
                  'Developer')
              .toString(),
          track: TrackCommunity.fromTrackName(
            (doc[FirebaseConstants.fieldTrack] ?? '').toString(),
          ).shortLabel,
          photoUrl: (doc[FirebaseConstants.fieldPhotoUrl] ?? '').toString(),
        );
      }
    } catch (_) {}
    return (
      name: _auth.currentUser?.displayName?.trim().isNotEmpty == true
          ? _auth.currentUser!.displayName!.trim()
          : 'Developer',
      track: '',
      photoUrl: _auth.currentUser?.photoURL ?? '',
    );
  }

  // Send a text and/or attachment message (with optional reply) to a community.
  Future<void> sendCommunityMessage({
    required String trackId,
    String communityName = '',
    List<CommunityMember> members = const [],
    String text = '',
    ChatAttachment? attachment,
    ChatMessage? replyTo,
  }) async {
    final uid = _auth.currentUserId;
    final clean = text.trim();
    if (uid == null || (clean.isEmpty && attachment == null)) return;

    final sender = await _currentUserSnapshot(uid);
    final replySnippet = replyTo == null
        ? ''
        : (replyTo.text.isNotEmpty
              ? replyTo.text
              : replyTo.isImageAttachment
              ? '📷 Photo'
              : '📎 ${replyTo.attachmentName}');

    await _firestore.addDocument(
      collectionPath: _messagesPath(trackId),
      data: {
        'channelId': trackId,
        'senderId': uid,
        'senderName': sender.name,
        'senderTrack': sender.track,
        'senderPhotoUrl': sender.photoUrl,
        'text': clean,
        'readBy': [uid],
        'isEdited': false,
        'isDeleted': false,
        if (attachment != null) ...{
          'attachmentUrl': attachment.url,
          'attachmentName': attachment.name,
          'attachmentType': attachment.type,
        },
        if (replyTo != null) ...{
          'replyToId': replyTo.id,
          'replyToSender': replyTo.senderName,
          'replyToText': replySnippet,
        },
        'createdAt': _firestore.serverTimestamp,
      },
    );

    // Notify developers mentioned via @handle or @everyone in this Track Community.
    if (clean.contains('@') &&
        members.isNotEmpty &&
        ServiceLocator.isRegistered<NotificationsRepository>()) {
      final notifRepo = ServiceLocator.get<NotificationsRepository>();
      final resolvedCommunity = communityName.trim().isNotEmpty
          ? communityName.trim()
          : 'Community';
      final lower = clean.toLowerCase();
      final mentionsEveryone = lower.contains('@everyone');

      for (final m in members.take(30)) {
        if (m.id.isEmpty || m.id == uid) continue;
        final handle = m.handle.replaceAll('@', '').trim().toLowerCase();
        final first = m.name.trim().split(' ').first.toLowerCase();
        final compact = m.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
        final isMentioned =
            mentionsEveryone ||
            (handle.isNotEmpty && lower.contains('@$handle')) ||
            (compact.length >= 3 && lower.contains('@$compact')) ||
            (first.length >= 3 && lower.contains('@$first'));
        if (!isMentioned) continue;

        await notifRepo.sendNotification(
          recipientId: m.id,
          type: AppNotificationType.community,
          title: mentionsEveryone
              ? '${sender.name} mentioned @everyone • $resolvedCommunity'
              : '${sender.name} mentioned you • $resolvedCommunity',
          body: clean,
          senderName: sender.name,
          targetRoute: AppRoutes.trackCommunities,
          targetId: trackId,
        );
      }
    }
  }

  // Mark unread community messages from other developers as read.
  Future<void> markCommunityMessagesRead({
    required String trackId,
    required List<ChatMessage> messages,
  }) async {
    final uid = _auth.currentUserId;
    if (uid == null) return;
    final path = _messagesPath(trackId);
    for (final m in messages) {
      if (m.id.isEmpty || m.senderId == uid || m.readBy.contains(uid)) continue;
      try {
        await _firestore.updateDocument(
          collectionPath: path,
          docId: m.id,
          data: {
            'readBy': FieldValue.arrayUnion([uid]),
          },
        );
      } catch (_) {}
    }
  }

  // Edit a community message text (sender only).
  Future<void> editCommunityMessage({
    required String trackId,
    required String messageId,
    required String newText,
  }) async {
    final clean = newText.trim();
    if (messageId.isEmpty || clean.isEmpty) return;
    await _firestore.updateDocument(
      collectionPath: _messagesPath(trackId),
      docId: messageId,
      data: {
        'text': clean,
        'isEdited': true,
        'editedAt': _firestore.serverTimestamp,
      },
    );
  }

  // Soft-delete a community message (sender only).
  Future<void> deleteCommunityMessage({
    required String trackId,
    required String messageId,
  }) async {
    if (messageId.isEmpty) return;
    await _firestore.updateDocument(
      collectionPath: _messagesPath(trackId),
      docId: messageId,
      data: {
        'text': '',
        'isDeleted': true,
        'attachmentUrl': '',
        'attachmentName': '',
        'attachmentType': '',
      },
    );
  }
}
