import 'package:cloud_firestore/cloud_firestore.dart';

// Channel definition inside a team chat (e.g. General, Track Leaders, UI/UX, Mobile).
class ChatChannel {
  const ChatChannel({
    required this.id,
    required this.label,
    this.subtitle = '',
  });

  final String id;
  final String label;
  final String subtitle;

  static String normalizeId(String raw) =>
      raw.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
}

// Attachment payload sent with a chat message.
class ChatAttachment {
  const ChatAttachment({
    required this.url,
    required this.name,
    required this.type, // 'image' or 'file'
  });

  final String url;
  final String name;
  final String type;

  bool get isImage => type == 'image';
}

// Message stored in teams/{teamId}/messages or directChats/{chatId}/messages.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    this.senderTrack = '',
    this.senderPhotoUrl = '',
    required this.text,
    this.channelId = 'general',
    required this.createdAt,
    this.readBy = const [],
    this.isEdited = false,
    this.isDeleted = false,
    this.attachmentUrl = '',
    this.attachmentName = '',
    this.attachmentType = '',
    this.replyToId = '',
    this.replyToSender = '',
    this.replyToText = '',
  });

  final String id;
  final String senderId;
  final String senderName;
  final String senderTrack;
  final String senderPhotoUrl;
  final String text;
  final String channelId;
  final DateTime createdAt;
  final List<String> readBy;
  final bool isEdited;
  final bool isDeleted;
  final String attachmentUrl;
  final String attachmentName;
  final String attachmentType;
  final String replyToId;
  final String replyToSender;
  final String replyToText;

  bool get hasAttachment => attachmentUrl.trim().isNotEmpty;
  bool get isImageAttachment => hasAttachment && attachmentType == 'image';
  bool get isReadByOthers => readBy.any((uid) => uid != senderId);
  bool get hasReply => replyToSender.trim().isNotEmpty;

  factory ChatMessage.fromFirestore(Map<String, dynamic> map) {
    final rawCreated = map['createdAt'];
    DateTime created;
    if (rawCreated is Timestamp) {
      created = rawCreated.toDate();
    } else if (rawCreated is String) {
      created = DateTime.tryParse(rawCreated) ?? DateTime.now();
    } else {
      created = DateTime.now();
    }
    final rawReadBy = map['readBy'];
    final readBy = rawReadBy is Iterable
        ? rawReadBy.map((e) => e.toString()).toList()
        : const <String>[];
    return ChatMessage(
      id: (map['id'] ?? '').toString(),
      senderId: (map['senderId'] ?? '').toString(),
      senderName: (map['senderName'] ?? 'Member').toString(),
      senderTrack: (map['senderTrack'] ?? '').toString(),
      senderPhotoUrl: (map['senderPhotoUrl'] ?? '').toString(),
      text: (map['text'] ?? '').toString(),
      channelId: (map['channelId'] ?? 'general').toString(),
      createdAt: created,
      readBy: readBy,
      isEdited: map['isEdited'] == true,
      isDeleted: map['isDeleted'] == true,
      attachmentUrl: (map['attachmentUrl'] ?? '').toString(),
      attachmentName: (map['attachmentName'] ?? '').toString(),
      attachmentType: (map['attachmentType'] ?? '').toString(),
      replyToId: (map['replyToId'] ?? '').toString(),
      replyToSender: (map['replyToSender'] ?? '').toString(),
      replyToText: (map['replyToText'] ?? '').toString(),
    );
  }
}

// Direct 1-on-1 conversation thread stored in directChats/{chatId}.
class DirectChatThread {
  const DirectChatThread({
    required this.chatId,
    required this.peerId,
    required this.peerName,
    this.peerTrack = '',
    this.peerPhotoUrl = '',
    this.peerHandle = '',
    this.lastMessage = '',
    this.lastSenderId = '',
    this.lastMessageAt,
    this.unreadCount = 0,
  });

  final String chatId;
  final String peerId;
  final String peerName;
  final String peerTrack;
  final String peerPhotoUrl;
  final String peerHandle;
  final String lastMessage;
  final String lastSenderId;
  final DateTime? lastMessageAt;
  final int unreadCount;

  // Deterministic sorted chatId for any pair of user IDs.
  static String buildChatId(String uidA, String uidB) {
    final sorted = [uidA, uidB]..sort();
    return '${sorted[0]}_${sorted[1]}';
  }

  factory DirectChatThread.fromFirestore(
    Map<String, dynamic> map, {
    required String currentUid,
  }) {
    final chatId = (map['id'] ?? '').toString();
    final rawIds = map['participantIds'];
    final ids = rawIds is Iterable
        ? rawIds.map((e) => e.toString()).toList()
        : const <String>[];
    final peerId = ids.firstWhere((id) => id != currentUid, orElse: () => '');

    final participants = map['participants'] is Map
        ? Map<String, dynamic>.from(map['participants'] as Map)
        : const <String, dynamic>{};
    final peerMap = participants[peerId] is Map
        ? Map<String, dynamic>.from(participants[peerId] as Map)
        : const <String, dynamic>{};

    final rawTime = map['lastMessageAt'] ?? map['updatedAt'];
    DateTime? lastAt;
    if (rawTime is Timestamp) {
      lastAt = rawTime.toDate();
    } else if (rawTime is String) {
      lastAt = DateTime.tryParse(rawTime);
    }

    final rawUnread = map['unreadCounts'];
    int unread = 0;
    if (rawUnread is Map && rawUnread[currentUid] is num) {
      unread = (rawUnread[currentUid] as num).toInt();
    }

    return DirectChatThread(
      chatId: chatId,
      peerId: peerId,
      peerName: (peerMap['name'] ?? 'Developer').toString(),
      peerTrack: (peerMap['track'] ?? '').toString(),
      peerPhotoUrl: (peerMap['photoUrl'] ?? '').toString(),
      peerHandle: (peerMap['handle'] ?? '').toString(),
      lastMessage: (map['lastMessage'] ?? '').toString(),
      lastSenderId: (map['lastSenderId'] ?? '').toString(),
      lastMessageAt: lastAt,
      unreadCount: unread < 0 ? 0 : unread,
    );
  }
}
