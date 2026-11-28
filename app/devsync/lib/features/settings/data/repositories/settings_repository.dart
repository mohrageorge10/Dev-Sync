import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/services/firebase/firebase_auth_service.dart';
import 'package:devsync/core/services/firebase/firebase_constants.dart';
import 'package:devsync/core/services/firebase/firestore_service.dart';
import 'package:devsync/core/services/firebase/presence_service.dart';
import 'package:devsync/features/settings/data/models/user_settings.dart';

// Repository for persisting user settings, security actions, and account deletion.
class SettingsRepository {
  SettingsRepository({
    required FirestoreService firestoreService,
    required FirebaseAuthService authService,
  }) : _firestore = firestoreService,
       _auth = authService;

  final FirestoreService _firestore;
  final FirebaseAuthService _auth;

  String get userEmail => _auth.currentUser?.email ?? '';

  bool get isEmailVerified => _auth.currentUser?.emailVerified ?? false;

  bool get hasPasswordProvider {
    final providers = _auth.currentUser?.providerData ?? const [];
    return providers.any((p) => p.providerId == 'password');
  }

  bool get hasGoogleProvider {
    final providers = _auth.currentUser?.providerData ?? const [];
    return providers.any((p) => p.providerId == 'google.com');
  }

  // Real-time stream of user preferences from users/{uid}.settings.
  Stream<UserSettings> watchSettings() {
    final uid = _auth.currentUserId;
    if (uid == null) return Stream.value(const UserSettings());
    return _firestore
        .documentStream(
          collectionPath: FirebaseConstants.usersCollection,
          docId: uid,
        )
        .map((doc) {
          final raw = doc?['settings'];
          final map = raw is Map ? Map<String, dynamic>.from(raw) : null;
          return UserSettings.fromMap(map);
        });
  }

  // Persist updated preferences to Firestore and sync live presence visibility.
  Future<void> saveSettings(UserSettings settings) async {
    final uid = _auth.currentUserId;
    if (uid == null) return;
    await _firestore.setDocument(
      collectionPath: FirebaseConstants.usersCollection,
      docId: uid,
      data: {
        'settings': settings.toMap(),
      },
      merge: true,
    );
    if (ServiceLocator.isRegistered<PresenceService>()) {
      await ServiceLocator.get<PresenceService>().setShowOnlineStatus(
        settings.showOnlineStatus,
      );
    }
  }

  // Re-authenticate with current password and update to a new password.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _auth.reauthenticateWithPassword(currentPassword: currentPassword);
    await _auth.updatePassword(newPassword: newPassword);
  }

  // Send Firebase password reset email to the signed-in address.
  Future<void> sendPasswordReset() async {
    final email = userEmail.trim();
    if (email.isEmpty) return;
    await _auth.sendPasswordResetEmail(email: email);
  }

  // Delete Firestore profile document and Firebase Auth user.
  Future<void> deleteAccount({String? currentPassword}) async {
    final uid = _auth.currentUserId;
    if (hasPasswordProvider &&
        currentPassword != null &&
        currentPassword.isNotEmpty) {
      await _auth.reauthenticateWithPassword(currentPassword: currentPassword);
    }
    if (uid != null) {
      try {
        await _firestore.deleteDocument(
          collectionPath: FirebaseConstants.usersCollection,
          docId: uid,
        );
      } catch (_) {}
    }
    await _auth.deleteCurrentUser();
  }
}
