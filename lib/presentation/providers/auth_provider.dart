import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/config/google_sign_in_config.dart';
import '../../core/database/database_helper.dart';
import '../../core/platform/android_signing_info.dart';
import '../../core/preferences/app_preferences.dart';
import '../../data/backup/backup_service.dart';
import '../../data/services/user_profile_service.dart';
import '../bootstrap/local_data_refresh.dart';

/// What to do with another account's local data when a different user signs in.
enum AccountSwitchChoice { backupAndErase, erase, cancel }

/// Backup before an account switch failed; local data was left untouched.
class AccountSwitchBackupException implements Exception {
  AccountSwitchBackupException(this.cause);
  final Object cause;

  @override
  String toString() => 'AccountSwitchBackupException: $cause';
}

/// Firebase Auth gate + post-login local DB binding & Firestore profile sync.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required AppPreferences prefs,
    required bool firebaseAuthEnabled,
    required DatabaseHelper databaseHelper,
    required BackupService backupService,
  }) : _prefs = prefs,
       _firebaseAuthEnabled = firebaseAuthEnabled,
       _db = databaseHelper,
       _backupService = backupService {
    if (_firebaseAuthEnabled) {
      _authSub = FirebaseAuth.instance.authStateChanges().listen((_) {
        notifyListeners();
      });
    }
  }

  final AppPreferences _prefs;
  final DatabaseHelper _db;
  final BackupService _backupService;
  final UserProfileService _profileService = UserProfileService();
  final bool _firebaseAuthEnabled;
  StreamSubscription<User?>? _authSub;

  bool get firebaseAuthEnabled => _firebaseAuthEnabled;

  User? get firebaseUser =>
      _firebaseAuthEnabled ? FirebaseAuth.instance.currentUser : null;

  bool get isLoggedIn =>
      !_firebaseAuthEnabled || FirebaseAuth.instance.currentUser != null;

  /// Binds local data to [user] after sign-in.
  ///
  /// When the device holds another account's ledger, [confirmAccountSwitch] is
  /// asked first. Returns false (and signs out) if the user cancels, so the
  /// existing data is never erased without consent.
  Future<bool> handleSuccessfulLogin(
    BuildContext context,
    User user, {
    required Future<AccountSwitchChoice> Function() confirmAccountSwitch,
    Future<void> Function(String backupPath)? onBackupSaved,
  }) async {
    final bound = _prefs.boundLocalDataFirebaseUid;

    if (bound != null && bound != user.uid) {
      final db = _db;
      if (await db.hasUserData()) {
        final choice = await confirmAccountSwitch();
        if (choice == AccountSwitchChoice.cancel) {
          await signOut();
          return false;
        }
        if (choice == AccountSwitchChoice.backupAndErase) {
          final String path;
          try {
            path = await _backupService.exportToDocumentsFile();
          } catch (e) {
            // Nothing has been erased yet: sign out and keep the data.
            await signOut();
            throw AccountSwitchBackupException(e);
          }
          await onBackupSaved?.call(path);
        }
      }
      // Different account logged in: wipe previous user's local database.
      await db.wipeLocalDatabase();
    }

    await _prefs.setLegalTermsAccepted(true);
    await _prefs.setBoundLocalDataFirebaseUid(user.uid);
    try {
      await _profileService.syncRemoteProfile(user);
    } catch (_) {
      // Firestore may be offline or rules misconfigured — local ledger still works.
    }
    if (context.mounted) {
      await refreshAllLocalDataCaches(context);
    }
    return true;
  }

  Future<UserCredential> signInWithEmailPassword({
    required String email,
    required String password,
  }) {
    return FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<UserCredential> registerWithEmailPassword({
    required String email,
    required String password,
  }) {
    return FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  static Future<void>? _googleInit;

  /// google_sign_in 7 is a singleton that must be initialized exactly once.
  ///
  /// [kGoogleOAuthWebClientId] is passed as `serverClientId` so Firebase gets a
  /// non-null `idToken`; when empty, the google-services plugin's
  /// `default_web_client_id` is used on Android.
  Future<GoogleSignIn> _googleSignIn() async {
    final webId = kGoogleOAuthWebClientId.trim();
    _googleInit ??= GoogleSignIn.instance.initialize(
      serverClientId: webId.isEmpty ? null : webId,
    );
    try {
      await _googleInit;
    } catch (_) {
      _googleInit = null; // allow a retry after a failed initialization
      rethrow;
    }
    return GoogleSignIn.instance;
  }

  Future<String> _androidSigningHint() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return '';
    }
    final sha1 = await AndroidSigningInfo.getSigningSha1();
    if (sha1 == null || sha1.isEmpty) return '';
    return ' App signing SHA-1: $sha1 — add this to Firebase if missing, '
        'then download new google-services.json and rebuild.';
  }

  Future<UserCredential> signInWithGoogle() async {
    final googleSignIn = await _googleSignIn();
    final GoogleSignInAccount account;
    try {
      account = await googleSignIn.authenticate();
    } on GoogleSignInException catch (e) {
      switch (e.code) {
        case GoogleSignInExceptionCode.canceled:
        case GoogleSignInExceptionCode.interrupted:
          throw FirebaseAuthException(
            code: 'google-sign-in-aborted',
            message: 'Google sign-in was cancelled.',
          );
        case GoogleSignInExceptionCode.clientConfigurationError:
        case GoogleSignInExceptionCode.providerConfigurationError:
          final signingHint = await _androidSigningHint();
          throw FirebaseAuthException(
            code: 'google-android-config',
            message:
                'Google Sign-In is not configured correctly.$signingHint '
                'Check Play Console → Setup → App integrity → App signing key SHA-1 '
                'is in Firebase, and Authentication → Google → Web SDK is configured.',
          );
        default:
          throw FirebaseAuthException(
            code: e.code.name,
            message: e.description ?? 'Google sign-in failed.',
          );
      }
    }
    final auth = account.authentication;
    if (auth.idToken == null) {
      throw FirebaseAuthException(
        code: 'google-missing-id-token',
        message:
            'Google did not return an ID token (Firebase needs it). '
            'Set kGoogleOAuthWebClientId in '
            'lib/core/config/google_sign_in_config.dart to your Firebase '
            'Web client ID (Project settings → Web app). '
            'If google-services.json has empty "oauth_client", add SHA-1 and redownload.',
      );
    }
    // Firebase only needs the ID token; google_sign_in 7 hands out access
    // tokens through a separate authorization step we do not use.
    final credential = GoogleAuthProvider.credential(idToken: auth.idToken);
    return FirebaseAuth.instance.signInWithCredential(credential);
  }

  Future<void> signOut() async {
    if (!_firebaseAuthEnabled) return;
    try {
      await (await _googleSignIn()).signOut();
    } catch (e) {
      // Not signed in with Google: nothing to sign out of.
      debugPrint('[AuthProvider] Google sign-out skipped: $e');
    }
    await FirebaseAuth.instance.signOut();
    notifyListeners();
  }

  /// Deletes user cloud profile and Firebase Auth account (compliance with Store policy).
  Future<bool> deleteAccount(BuildContext context) async {
    if (!_firebaseAuthEnabled) return false;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;

    try {
      await _profileService.deleteRemoteProfile(user.uid);
    } catch (e) {
      debugPrint(
        '[AuthProvider] remote profile delete failed (proceeding): $e',
      );
    }

    try {
      await user.delete();
      // Only unbind once the account is really gone: if delete() fails (e.g.
      // requires-recent-login) the same user must keep their local ledger.
      await _prefs.setBoundLocalDataFirebaseUid('');
      try {
        await (await _googleSignIn()).signOut();
      } catch (e) {
        debugPrint('[AuthProvider] Google sign-out skipped: $e');
      }
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint(
        '[AuthProvider] delete account error: ${e.code} - ${e.message}',
      );
      rethrow;
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
