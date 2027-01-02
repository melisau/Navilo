import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Sends a Supabase Auth request and returns the decoded JSON body.
typedef AuthPost = Future<dynamic> Function(
    String path, Map<String, dynamic> body,
    {Map<String, String>? query});

class SubmissionHttpException extends HttpException {
  SubmissionHttpException(this.statusCode)
      : super('Catalogue submission HTTP $statusCode');
  final int statusCode;
}

abstract class RefreshTokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> delete();
}

/// Android Keystore / iOS Keychain backed storage.
class SecureRefreshTokenStore implements RefreshTokenStore {
  const SecureRefreshTokenStore();
  static const _key = 'navilo.community.refresh_token';
  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> read() => _storage.read(key: _key);
  @override
  Future<void> write(String token) => _storage.write(key: _key, value: token);
  @override
  Future<void> delete() => _storage.delete(key: _key);
}

/// One anonymous contributor per installation, so a rescan replaces that
/// contributor's pending row instead of adding another one.
class CommunitySession {
  CommunitySession(this._store, {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  final RefreshTokenStore _store;
  final DateTime Function() _now;
  String? _accessToken;
  String? _refreshToken;
  DateTime? _expiresAt;
  Future<String>? _opening;

  /// Concurrent callers share one request: two sign-ups would create two users,
  /// and a refresh token can only be exchanged once.
  Future<String> accessToken(AuthPost post) {
    final token = _accessToken;
    if (token != null && _now().isBefore(_expiresAt!)) {
      return Future.value(token);
    }
    return _opening ??= _open(post).whenComplete(() {
      _opening = null;
    });
  }

  /// Forces a refresh on the next request, e.g. after HTTP 401.
  void expireAccessToken() => _accessToken = null;

  /// Removes the stored contributor identity from this device.
  Future<void> forget() async {
    try {
      await _opening;
    } catch (_) {
      // The session being opened is discarded either way.
    }
    _accessToken = null;
    _refreshToken = null;
    await _store.delete();
  }

  Future<String> _open(AuthPost post) async {
    final refresh = _refreshToken ?? await _readStored();
    if (refresh != null) {
      try {
        return await _keep(await post(
            '/auth/v1/token', {'refresh_token': refresh},
            query: {'grant_type': 'refresh_token'}));
      } on SubmissionHttpException catch (error) {
        // Only a refused token justifies a new user. Offline, rate limits and
        // server errors keep the token for the next retry.
        if (!const {400, 401, 403}.contains(error.statusCode)) rethrow;
        _refreshToken = null;
      }
    }
    // Enable Anonymous Sign-ins in the Supabase Auth dashboard.
    return _keep(await post('/auth/v1/signup', <String, dynamic>{}));
  }

  Future<String?> _readStored() async {
    try {
      return await _store.read();
    } catch (_) {
      // Unreadable, e.g. restored from a backup without its Keystore key.
      return null;
    }
  }

  Future<String> _keep(dynamic session) async {
    final access = session is Map ? session['access_token'] : null;
    if (access is! String) throw const FormatException('No session');
    final refresh = session['refresh_token'];
    final seconds = session['expires_in'];
    _accessToken = access;
    // Renew a minute early so a token cannot lapse mid-request.
    _expiresAt =
        _now().add(Duration(seconds: (seconds is int ? seconds : 3600) - 60));
    if (refresh is String) {
      _refreshToken = refresh;
      try {
        await _store.write(refresh);
      } catch (_) {
        // Still usable until the app closes.
      }
    }
    return access;
  }
}
