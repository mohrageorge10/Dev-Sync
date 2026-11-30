// User privacy and notification preferences stored in users/{uid}.settings.
class UserSettings {
  const UserSettings({
    this.showOnlineStatus = true,
    this.openToCollaborate = true,
    this.allowDirectMessages = true,
    this.notifyInvitations = true,
    this.notifyTasks = true,
    this.notifyChatMentions = true,
    this.notifyCommunity = true,
  });

  final bool showOnlineStatus;
  final bool openToCollaborate;
  final bool allowDirectMessages;
  final bool notifyInvitations;
  final bool notifyTasks;
  final bool notifyChatMentions;
  final bool notifyCommunity;

  factory UserSettings.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const UserSettings();
    return UserSettings(
      showOnlineStatus: map['showOnlineStatus'] != false,
      openToCollaborate: map['openToCollaborate'] != false,
      allowDirectMessages: map['allowDirectMessages'] != false,
      notifyInvitations: map['notifyInvitations'] != false,
      notifyTasks: map['notifyTasks'] != false,
      notifyChatMentions: map['notifyChatMentions'] != false,
      notifyCommunity: map['notifyCommunity'] != false,
    );
  }

  Map<String, dynamic> toMap() => {
    'showOnlineStatus': showOnlineStatus,
    'openToCollaborate': openToCollaborate,
    'allowDirectMessages': allowDirectMessages,
    'notifyInvitations': notifyInvitations,
    'notifyTasks': notifyTasks,
    'notifyChatMentions': notifyChatMentions,
    'notifyCommunity': notifyCommunity,
  };

  UserSettings copyWith({
    bool? showOnlineStatus,
    bool? openToCollaborate,
    bool? allowDirectMessages,
    bool? notifyInvitations,
    bool? notifyTasks,
    bool? notifyChatMentions,
    bool? notifyCommunity,
  }) {
    return UserSettings(
      showOnlineStatus: showOnlineStatus ?? this.showOnlineStatus,
      openToCollaborate: openToCollaborate ?? this.openToCollaborate,
      allowDirectMessages: allowDirectMessages ?? this.allowDirectMessages,
      notifyInvitations: notifyInvitations ?? this.notifyInvitations,
      notifyTasks: notifyTasks ?? this.notifyTasks,
      notifyChatMentions: notifyChatMentions ?? this.notifyChatMentions,
      notifyCommunity: notifyCommunity ?? this.notifyCommunity,
    );
  }
}
