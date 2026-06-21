// Biometric app lock — ported from src/hooks/useAuth.ts (expo-local-authentication).
import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LockProvider extends ChangeNotifier {
  static const _key = '@lynk/biometricLock';
  final _auth = LocalAuthentication();

  bool _enabled = false;
  bool _locked = false;

  bool get enabled => _enabled;

  /// True when the lock is on AND the user hasn't authenticated this foreground session.
  bool get isLocked => _enabled && _locked;

  LockProvider() {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool(_key) ?? false;
    _locked = _enabled; // require unlock on cold start
    notifyListeners();
  }

  Future<bool> _canUseBiometrics() async {
    try {
      // isDeviceSupported() is true when biometrics OR a device PIN/passcode
      // is available — we allow either since biometricOnly is false.
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  /// Prompts for biometrics. Returns true if authenticated.
  Future<bool> authenticate({String reason = 'Unlock SBA'}) async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
        biometricOnly: false, // allow device PIN/passcode fallback
      );
      if (ok) {
        _locked = false;
        notifyListeners();
      }
      return ok;
    } catch (_) {
      return false;
    }
  }

  /// Toggle the lock. Enabling requires a successful auth first.
  /// Returns true if the new state was applied.
  Future<bool> setEnabled(bool value) async {
    if (value) {
      if (!await _canUseBiometrics()) return false;
      final ok = await authenticate(reason: 'Confirm to enable app lock');
      if (!ok) return false;
    }
    _enabled = value;
    _locked = false; // just authenticated, or turning off
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, value);
    return true;
  }

  /// Re-lock when the app returns from the background.
  void relock() {
    if (_enabled && !_locked) {
      _locked = true;
      notifyListeners();
    }
  }
}
