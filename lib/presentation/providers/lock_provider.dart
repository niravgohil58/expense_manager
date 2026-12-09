import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/preferences/app_preferences.dart';
import '../../core/security/pin_hasher.dart';
import '../../core/security/pin_lockout_policy.dart';

/// Current PBKDF2 record (`pbkdf2-sha256$iterations$salt$hash`).
const _kPinHash = 'app_pin_hash_v2';

/// Legacy single-round SHA-256 hash and its salt; upgraded on next unlock.
const _kPinSha256 = 'app_pin_sha256_b64';
const _kPinSalt = 'app_pin_salt_b64';
const _kPinFailures = 'app_pin_failed_attempts';
const _kPinLockedUntilMs = 'app_pin_locked_until_ms';

/// Outcome of [LockProvider.attemptUnlock].
sealed class PinAttemptResult {
  const PinAttemptResult();
}

final class PinUnlocked extends PinAttemptResult {
  const PinUnlocked();
}

final class PinWrong extends PinAttemptResult {
  const PinWrong(this.attemptsBeforeLockout);

  /// Wrong PINs still allowed before entry is blocked.
  final int attemptsBeforeLockout;
}

final class PinLockedOut extends PinAttemptResult {
  const PinLockedOut(this.until);
  final DateTime until;
}

/// Stores a PBKDF2 PIN hash in secure storage and manages lock lifecycle.
class LockProvider extends ChangeNotifier with WidgetsBindingObserver {
  LockProvider(this._prefs) {
    WidgetsBinding.instance.addObserver(this);
    _bootstrap();
  }

  final AppPreferences _prefs;
  static const FlutterSecureStorage _secure = FlutterSecureStorage();

  bool _bootstrapDone = false;
  bool _sessionUnlocked = true;
  bool _lockOnResume = false;
  bool _temporarilySuppressed = false;

  /// Whether PIN hash exists in secure storage.
  bool _hasStoredPin = false;

  /// Consecutive wrong PINs; persisted so killing the app does not reset it.
  int _failedAttempts = 0;
  DateTime? _lockedUntil;

  /// When PIN entry is blocked until, or null when it is allowed now.
  DateTime? get lockedOutUntil {
    final until = _lockedUntil;
    if (until == null || !until.isAfter(DateTime.now())) return null;
    return until;
  }

  bool get sessionUnlocked => _sessionUnlocked;
  bool get needsLockOverlay =>
      _bootstrapDone &&
      _prefs.appLockEnabled &&
      _hasStoredPin &&
      !_sessionUnlocked;

  Future<void> _bootstrap() async {
    try {
      _hasStoredPin = await _readHasStoredPin();
      if (_prefs.appLockEnabled && _hasStoredPin) {
        _sessionUnlocked = false;
      }
      await _loadLockoutState();
    } catch (e) {
      debugPrint('[LockProvider] bootstrap failed: $e');
    } finally {
      _bootstrapDone = true;
      notifyListeners();
    }
  }

  Future<void> _loadLockoutState() async {
    _failedAttempts =
        int.tryParse(await _secure.read(key: _kPinFailures) ?? '') ?? 0;
    final ms = int.tryParse(await _secure.read(key: _kPinLockedUntilMs) ?? '');
    _lockedUntil = ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<bool> _readHasStoredPin() async {
    for (final key in const [_kPinHash, _kPinSha256]) {
      final v = await _secure.read(key: key);
      if (v != null && v.isNotEmpty) return true;
    }
    return false;
  }

  Future<void> _saveLockoutState() async {
    await _secure.write(key: _kPinFailures, value: '$_failedAttempts');
    final until = _lockedUntil;
    if (until == null) {
      await _secure.delete(key: _kPinLockedUntilMs);
    } else {
      await _secure.write(
        key: _kPinLockedUntilMs,
        value: '${until.millisecondsSinceEpoch}',
      );
    }
  }

  Future<void> _resetLockout() async {
    if (_failedAttempts == 0 && _lockedUntil == null) return;
    _failedAttempts = 0;
    _lockedUntil = null;
    await _saveLockoutState();
  }

  /// Checks [pin] from the lock screen, enforcing the persisted lockout.
  Future<PinAttemptResult> attemptUnlock(String pin) async {
    final blockedUntil = lockedOutUntil;
    if (blockedUntil != null) return PinLockedOut(blockedUntil);

    if (await verifyPin(pin)) return const PinUnlocked();

    _failedAttempts++;
    final lockout = pinLockoutFor(_failedAttempts);
    _lockedUntil = lockout == null ? null : DateTime.now().add(lockout);
    await _saveLockoutState();
    final until = _lockedUntil;
    if (until != null) return PinLockedOut(until);
    return PinWrong(kPinFreeAttempts - _failedAttempts);
  }

  Future<bool> hasStoredPin() async {
    _hasStoredPin = await _readHasStoredPin();
    return _hasStoredPin;
  }

  /// Temporarily suppress lock on pause/resume (e.g. system camera, gallery, file picker, Google sign-in).
  void suppressLockForExternalIntent() {
    _temporarilySuppressed = true;
  }

  /// Re-enable normal lock lifecycle.
  void clearLockSuppression() {
    _temporarilySuppressed = false;
  }

  /// Salted SHA-256 used by app versions before PBKDF2 (verify-only).
  String _legacySaltedHash(String pin, String saltB64) {
    final combined = [...base64Decode(saltB64), ...utf8.encode(pin)];
    return base64Encode(sha256.convert(combined).bytes);
  }

  Future<void> _storePinHash(String pin) async {
    final record = await compute(PinHasher.hash, pin);
    await _secure.write(key: _kPinHash, value: record);
    await _deleteLegacyPin();
  }

  Future<void> _deleteLegacyPin() async {
    await _secure.delete(key: _kPinSha256);
    await _secure.delete(key: _kPinSalt);
  }

  Future<void> setPin(String pin) async {
    if (pin.length < 4) throw ArgumentError('PIN too short');
    await _resetLockout();
    await _storePinHash(pin);
    await _prefs.setAppLockEnabled(true);
    _hasStoredPin = true;
    _sessionUnlocked = true;
    notifyListeners();
  }

  Future<void> clearPinAndDisable() async {
    await _resetLockout();
    await _secure.delete(key: _kPinHash);
    await _deleteLegacyPin();
    await _prefs.setAppLockEnabled(false);
    _hasStoredPin = false;
    _sessionUnlocked = true;
    notifyListeners();
  }

  Future<bool> verifyPin(String pin) async {
    final matches = await _matchesStoredPin(pin);
    if (matches) {
      _sessionUnlocked = true;
      _lockOnResume = false;
      await _resetLockout();
      notifyListeners();
    }
    return matches;
  }

  /// Checks [pin] against the stored hash, upgrading an old hash on success.
  Future<bool> _matchesStoredPin(String pin) async {
    final current = await _secure.read(key: _kPinHash);
    if (current != null && current.isNotEmpty) {
      final ok = await compute(_verifyRecord, (pin, current));
      if (ok && !PinHasher.isCurrent(current)) await _storePinHash(pin);
      return ok;
    }

    final legacyHash = await _secure.read(key: _kPinSha256);
    if (legacyHash == null || legacyHash.isEmpty) return false;
    final salt = await _secure.read(key: _kPinSalt);
    final ok = salt != null && salt.isNotEmpty
        ? PinHasher.constantTimeEquals(
            utf8.encode(_legacySaltedHash(pin, salt)),
            utf8.encode(legacyHash),
          )
        : PinHasher.constantTimeEquals(
            utf8.encode(base64Encode(sha256.convert(utf8.encode(pin)).bytes)),
            utf8.encode(legacyHash),
          );
    // Re-store only the hash: the caller handles unlock and lockout state.
    if (ok) await _storePinHash(pin);
    return ok;
  }

  void lockNow() {
    if (_prefs.appLockEnabled && _hasStoredPin) {
      _sessionUnlocked = false;
      notifyListeners();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_prefs.appLockEnabled || !_hasStoredPin) return;

    if (_temporarilySuppressed) {
      if (state == AppLifecycleState.resumed) {
        _temporarilySuppressed = false;
      }
      return;
    }

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _lockOnResume = true;
    }
    if (state == AppLifecycleState.resumed && _lockOnResume) {
      _sessionUnlocked = false;
      _lockOnResume = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

bool _verifyRecord((String, String) args) => PinHasher.verify(args.$1, args.$2);
