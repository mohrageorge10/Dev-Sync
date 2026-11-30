import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/routing/app_routes.dart';
import 'package:devsync/core/services/firebase/firebase_auth_service.dart';
import 'package:devsync/core/services/firebase/firebase_constants.dart';
import 'package:devsync/core/services/firebase/firestore_service.dart';
import 'package:devsync/features/chat/data/models/chat_message.dart';
import 'package:devsync/features/notifications/data/models/app_notification.dart';
import 'package:devsync/features/notifications/data/repositories/notifications_repository.dart';

// Real-time Firestore repository for Team/Track chats and Direct Messages (DMs).
class ChatRepository {
  ChatRepository({
    required FirestoreService firestoreService,
    required FirebaseAuthService authService,
  }) : _firestore = firestoreService,
       _auth = authService;

  static const directChatsCollection = 'directChats';
  static const messagesSubcollection = 'messages';

  final FirestoreService _firestore;
  final FirebaseAuthService _auth;

  String? _cachedDirectChatsUid;
  Stream<List<DirectChatThread>>? _cachedDirectChatsStream;
  List<DirectChatThread>? _lastDirectChats;

  String? get currentUserId => _auth.currentUserId;

  String _teamMessagesPath(String teamId) =>
      '${FirebaseConstants.teamsCollection}/$teamId/$messagesSubcollection';

  String _directMessagesPath(String chatId) =>
      '$directChatsCollection/$chatId/$messagesSubcollection';

  Future<({String name, String track, String photoUrl, String handle})>
  _currentUserSnapshot(String uid) async {
    try {
      final doc = await _firestore.getDocument(
        collectionPath: FirebaseConstants.usersCollection,
        docId: uid,
      );
      if (doc != null) {
        final name =
            (doc[FirebaseConstants.fieldName] ??
                    _auth.currentUser?.displayName ??
                    'Developer')
                .toString();
        final rawUser = (doc['username'] ??
                doc[FirebaseConstants.fieldPublicId] ??
                name.toLowerCase().replaceAll(' ', ''))
            .toString();
        return (
          name: name,
          track: (doc[FirebaseConstants.fieldTrack] ?? '').toString(),
          photoUrl: (doc[FirebaseConstants.fieldPhotoUrl] ?? '').toString(),
          handle: rawUser.startsWith('@') ? rawUser : '@$rawUser',
        );
      }
    } catch (_) {}
    final fallback = _auth.currentUser?.displayName?.trim().isNotEmpty == true
        ? _auth.currentUser!.displayName!.trim()
        : 'Developer';
    return (
      name: fallback,
      track: '',
      photoUrl: _auth.currentUser?.photoURL ?? '',
      handle: '@${fallback.toLowerCase().replaceAll(' ', '')}',
    );
  }

  // Real-time stream of ALL messages across a team (used for channel list previews & unread counts).
  Stream<List<ChatMessage>> watchAllTeamMessages(String teamId) {
    return _firestore
        .collectionStream(collectionPath: _teamMessagesPath(teamId))
        .map((docs) {
          final list = docs.map(ChatMessage.fromFirestore).toList();
          list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
          return list;
        });
  }

  // Real-time stream of messages for a specific team channel.
  Stream<List<ChatMessage>> watchTeamMessages({
    required String teamId,
    required String channelId,
  }) {
    return watchAllTeamMessages(teamId).map(
      (all) => all.where((m) => m.channelId == channelId).toList(),
    );
  }

  // Send a text and/or attachment message (with optional reply) to a team channel.
  Future<void> sendTeamMessage({
    required String teamId,
    required String channelId,
    String teamName = '',
    String channelLabel = '',
    List<({String id, String name, String handle})> roomMembers = const [],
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
      collectionPath: _teamMessagesPath(teamId),
      data: {
        'channelId': channelId,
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

    // Notify team room members with clear Team + Channel context.
    if (roomMembers.isNotEmpty &&
        ServiceLocator.isRegistered<NotificationsRepository>()) {
      final notifRepo = ServiceLocator.get<NotificationsRepository>();
      final resolvedTeam = teamName.trim().isNotEmpty ? teamName.trim() : 'Team';
      final resolvedChannel =
          channelLabel.trim().isNotEmpty ? channelLabel.trim() : '#$channelId';
      final preview = clean.isNotEmpty
          ? clean
          : (attachment?.isImage == true
                ? '📷 Sent a photo'
                : '📎 ${attachment?.name ?? 'Attachment'}');
      final lower = clean.toLowerCase();
      final mentionsEveryone = lower.contains('@everyone');

      for (final m in roomMembers.take(20)) {
        if (m.id.isEmpty || m.id == uid) continue;
        final handle = m.handle.replaceAll('@', '').trim().toLowerCase();
        final first = m.name.trim().split(' ').first.toLowerCase();
        final isMentioned =
            mentionsEveryone ||
            (handle.isNotEmpty && lower.contains('@$handle')) ||
            (first.length >= 3 && lower.contains('@$first'));

        await notifRepo.sendNotification(
          recipientId: m.id,
          type: AppNotificationType.mention,
          title: isMentioned
              ? '${sender.name} mentioned you • $resolvedTeam ($resolvedChannel)'
              : '$resolvedTeam • $resolvedChannel',
          body: isMentioned ? preview : '${sender.name}: $preview',
          senderName: sender.name,
          targetRoute: AppRoutes.myTeams,
          targetId: teamId,
        );
      }
    }
  }

  // Mark unread team messages from other users as read by the current user.
  Future<void> markTeamMessagesRead({
    required String teamId,
    required List<ChatMessage> messages,
  }) async {
    final uid = _auth.currentUserId;
    if (uid == null) return;
    final path = _teamMessagesPath(teamId);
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

  // Edit a team message text (sender only).
  Future<void> editTeamMessage({
    required String teamId,
    required String messageId,
    required String newText,
  }) async {
    final clean = newText.trim();
    if (messageId.isEmpty || clean.isEmpty) return;
    await _firestore.updateDocument(
      collectionPath: _teamMessagesPath(teamId),
      docId: messageId,
      data: {
        'text': clean,
        'isEdited': true,
        'editedAt': _firestore.serverTimestamp,
      },
    );
  }

  // Soft-delete a team message (sender only).
  Future<void> deleteTeamMessage({
    required String teamId,
    required String messageId,
  }) async {
    if (messageId.isEmpty) return;
    await _firestore.updateDocument(
      collectionPath: _teamMessagesPath(teamId),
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

  // Ensure a deterministic 1-on-1 direct chat document exists and return its chatId.
  Future<String> ensureDirectChat({
    required String peerId,
    required String peerName,
    String peerTrack = '',
    String peerPhotoUrl = '',
    String peerHandle = '',
  }) async {
    final uid = _auth.currentUserId;
    if (uid == null) return '';

    final chatId = DirectChatThread.buildChatId(uid, peerId);
    final me = await _currentUserSnapshot(uid);

    await _firestore.setDocument(
      collectionPath: directChatsCollection,
      docId: chatId,
      data: {
        'participantIds': [uid, peerId],
        'participants': {
          uid: {
            'name': me.name,
            'track': me.track,
            'photoUrl': me.photoUrl,
            'handle': me.handle,
          },
          peerId: {
            'name': peerName,
            'track': peerTrack,
            'photoUrl': peerPhotoUrl,
            'handle': peerHandle,
          },
        },
        'updatedAt': _firestore.serverTimestamp,
      },
      merge: true,
    );
    return chatId;
  }

  // Shared broadcast stream of all direct chats to avoid duplicate Firestore listeners.
  Stream<List<DirectChatThread>> _ensureDirectChatsStream(String uid) {
    if (_cachedDirectChatsUid != uid || _cachedDirectChatsStream == null) {
      _cachedDirectChatsUid = uid;
      _lastDirectChats = null;
      _cachedDirectChatsStream = _firestore
          .collectionStream(
            collectionPath: directChatsCollection,
            queryBuilder: (q) => q.where('participantIds', arrayContains: uid),
          )
          .map((docs) {
            final threads = docs
                .map((d) => DirectChatThread.fromFirestore(d, currentUid: uid))
                .where((t) => t.peerId.isNotEmpty)
                .toList();
            threads.sort((a, b) {
              final ta =
                  a.lastMessageAt ?? DateTime.fromMillisecondsSinceEpoch(0);
              final tb =
                  b.lastMessageAt ?? DateTime.fromMillisecondsSinceEpoch(0);
              return tb.compareTo(ta);
            });
            _lastDirectChats = threads;
            return threads;
          })
          .asBroadcastStream();
    }
    return _cachedDirectChatsStream!;
  }

  // Real-time stream of all direct chats, replaying the latest snapshot to late subscribers.
  Stream<List<DirectChatThread>> watchMyDirectChats() async* {
    final uid = _auth.currentUserId;
    if (uid == null) {
      yield const <DirectChatThread>[];
      return;
    }
    final stream = _ensureDirectChatsStream(uid);
    if (_lastDirectChats != null) {
      yield _lastDirectChats!;
    }
    yield* stream;
  }

  bool get hasDirectChatsSnapshot => _lastDirectChats != null;

  List<DirectChatThread> get lastDirectChats =>
      _lastDirectChats ?? const <DirectChatThread>[];

  // Real-time stream of messages inside a 1-on-1 direct chat.
  Stream<List<ChatMessage>> watchDirectMessages(String chatId) {
    return _firestore
        .collectionStream(collectionPath: _directMessagesPath(chatId))
        .map((docs) {
          final list = docs.map(ChatMessage.fromFirestore).toList();
          list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
          return list;
        });
  }

  // Send a text and/or attachment message (with optional reply) inside a 1-on-1 direct chat.
  Future<void> sendDirectMessage({
    required String chatId,
    required String peerId,
    required String peerName,
    String peerTrack = '',
    String peerPhotoUrl = '',
    String peerHandle = '',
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
      collectionPath: _directMessagesPath(chatId),
      data: {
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

    final preview = clean.isNotEmpty
        ? clean
        : (attachment?.isImage == true
            ? '📷 Photo'
            : '📎 ${attachment?.name ?? 'Attachment'}');

    await _firestore.setDocument(
      collectionPath: directChatsCollection,
      docId: chatId,
      data: {
        'participantIds': [uid, peerId],
        'participants': {
          uid: {
            'name': sender.name,
            'track': sender.track,
            'photoUrl': sender.photoUrl,
            'handle': sender.handle,
          },
          peerId: {
            'name': peerName,
            'track': peerTrack,
            'photoUrl': peerPhotoUrl,
            'handle': peerHandle,
          },
        },
        'lastMessage': preview,
        'lastSenderId': uid,
        'lastMessageAt': _firestore.serverTimestamp,
        'unreadCounts': {
          peerId: FieldValue.increment(1),
          uid: 0,
        },
        'updatedAt': _firestore.serverTimestamp,
      },
      merge: true,
    );

    if (ServiceLocator.isRegistered<NotificationsRepository>()) {
      await ServiceLocator.get<NotificationsRepository>().sendNotification(
        recipientId: peerId,
        type: AppNotificationType.directMessage,
        title: 'New message from ${sender.name}',
        body: preview,
        senderName: sender.name,
        targetRoute: AppRoutes.messagesInbox,
        targetId: chatId,
      );
    }
  }

  // Mark unread direct messages from peer as read by current user.
  Future<void> markDirectMessagesRead({
    required String chatId,
    required List<ChatMessage> messages,
  }) async {
    final uid = _auth.currentUserId;
    if (uid == null) return;
    final path = _directMessagesPath(chatId);
    bool updatedAny = false;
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
        updatedAny = true;
      } catch (_) {}
    }
    if (updatedAny) {
      try {
        await _firestore.setDocument(
          collectionPath: directChatsCollection,
          docId: chatId,
          data: {
            'unreadCounts': {uid: 0},
          },
          merge: true,
        );
      } catch (_) {}
    }
  }

  // Edit a direct message text (sender only).
  Future<void> editDirectMessage({
    required String chatId,
    required String messageId,
    required String newText,
  }) async {
    final clean = newText.trim();
    if (messageId.isEmpty || clean.isEmpty) return;
    await _firestore.updateDocument(
      collectionPath: _directMessagesPath(chatId),
      docId: messageId,
      data: {
        'text': clean,
        'isEdited': true,
        'editedAt': _firestore.serverTimestamp,
      },
    );
  }

  // Soft-delete a direct message (sender only).
  Future<void> deleteDirectMessage({
    required String chatId,
    required String messageId,
  }) async {
    if (messageId.isEmpty) return;
    await _firestore.updateDocument(
      collectionPath: _directMessagesPath(chatId),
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
