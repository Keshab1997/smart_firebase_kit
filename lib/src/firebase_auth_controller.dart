import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'firestore_user_store.dart';

class FirebaseAuthSession {
  final String uid;
  final String? email;
  final bool isAnonymous;
  final String idToken;
  final String refreshToken;
  final DateTime expiresAtUtc;

  const FirebaseAuthSession({
    required this.uid,
    this.email,
    required this.isAnonymous,
    required this.idToken,
    required this.refreshToken,
    required this.expiresAtUtc,
  });

  bool isExpiredAt(DateTime nowUtc) =>
      !expiresAtUtc.isAfter(nowUtc.add(const Duration(seconds: 45)));

  Map<String, dynamic> toJson() => <String, dynamic>{
        'uid': uid,
        if (email != null) 'email': email,
        'anon': isAnonymous,
        'idToken': idToken,
        'refreshToken': refreshToken,
        'exp': expiresAtUtc.toUtc().toIso8601String(),
      };

  factory FirebaseAuthSession.fromJson(Map<String, dynamic> json) {
    return FirebaseAuthSession(
      uid: json['uid'] as String? ?? '',
      email: json['email'] as String?,
      isAnonymous: json['anon'] as bool? ?? true,
      idToken: json['idToken'] as String? ?? '',
      refreshToken: json['refreshToken'] as String? ?? '',
      expiresAtUtc: DateTime.tryParse(json['exp'] as String? ?? '')?.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }
}

class SmartFirebaseAuthController extends ChangeNotifier {
  static const String _kSessionPrefsKey = 'smart_firebase.session_v1';
  static const String _kIdentityBase =
      'https://identitytoolkit.googleapis.com/v1';
  static const String _kSecureTokenBase =
      'https://securetoken.googleapis.com/v1';

  final String? webApiKey;
  final SharedPreferences _prefs;
  final http.Client _http;
  final DateTime Function() _now;

  FirebaseAuthSession? _session;
  bool _isBusy = false;
  String? _lastError;
  int _deletedAccountCount = 0;

  SmartFirebaseAuthController._({
    required this.webApiKey,
    required SharedPreferences prefs,
    required http.Client httpClient,
    required DateTime Function() now,
  })  : _prefs = prefs,
        _http = httpClient,
        _now = now {
    final raw = _prefs.getString(_kSessionPrefsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _session = FirebaseAuthSession.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      } catch (_) {}
    }
  }

  static Future<SmartFirebaseAuthController> create({
    String? webApiKey,
    SharedPreferences? prefs,
    http.Client? httpClient,
    DateTime Function()? now,
  }) async {
    final p = prefs ?? await SharedPreferences.getInstance();
    final trimmed = webApiKey?.trim();
    return SmartFirebaseAuthController._(
      webApiKey: (trimmed == null || trimmed.isEmpty) ? null : trimmed,
      prefs: p,
      httpClient: httpClient ?? http.Client(),
      now: now ?? DateTime.now,
    );
  }

  bool get isConfigured => webApiKey != null;
  FirebaseAuthSession? get session => _session;
  bool get isSignedIn => _session != null;
  bool get isAnonymousGuest => _session?.isAnonymous ?? false;
  bool get isBusy => _isBusy;
  String? get lastError => _lastError;
  int get deletedAccountCount => _deletedAccountCount;

  Future<void> _saveSession(FirebaseAuthSession? next) async {
    _session = next;
    if (next == null) {
      await _prefs.remove(_kSessionPrefsKey);
    } else {
      await _prefs.setString(_kSessionPrefsKey, jsonEncode(next.toJson()));
    }
  }

  Future<bool> signInAsGuest() async {
    if (!isConfigured) {
      final nowUtc = _now().toUtc();
      await _saveSession(
        FirebaseAuthSession(
          uid: 'offline_guest_${nowUtc.millisecondsSinceEpoch}',
          isAnonymous: true,
          idToken: 'offline_token',
          refreshToken: '',
          expiresAtUtc: nowUtc.add(const Duration(days: 3650)),
        ),
      );
      notifyListeners();
      return true;
    }
    return _identityPost(
      endpoint: 'accounts:signUp',
      body: const <String, dynamic>{'returnSecureToken': true},
      anonymous: true,
    );
  }

  Future<bool> signUpWithEmail({
    required String email,
    required String password,
  }) =>
      _identityPost(
        endpoint: 'accounts:signUp',
        body: <String, dynamic>{
          'email': email.trim(),
          'password': password,
          'returnSecureToken': true,
        },
        anonymous: false,
      );

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) =>
      _identityPost(
        endpoint: 'accounts:signInWithPassword',
        body: <String, dynamic>{
          'email': email.trim(),
          'password': password,
          'returnSecureToken': true,
        },
        anonymous: false,
      );

  /// Upgrades an anonymous guest account to a permanent email/password account
  /// while preserving the exact same Firebase `uid`!
  Future<bool> linkGuestToEmail({
    required String email,
    required String password,
  }) async {
    final token = await ensureValidIdToken();
    if (token == null || !isConfigured) return false;
    return _identityPost(
      endpoint: 'accounts:update',
      body: <String, dynamic>{
        'idToken': token,
        'email': email.trim(),
        'password': password,
        'returnSecureToken': true,
      },
      anonymous: false,
    );
  }

  Future<bool> _identityPost({
    required String endpoint,
    required Map<String, dynamic> body,
    required bool anonymous,
  }) async {
    if (!isConfigured) return false;
    _isBusy = true;
    _lastError = null;
    notifyListeners();
    try {
      final uri = Uri.parse('$_kIdentityBase/$endpoint?key=$webApiKey');
      final res = await _http.post(
        uri,
        headers: const <String, String>{'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      final map = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode >= 400) {
        final errObj = map['error'];
        final msg = errObj is Map<String, dynamic>
            ? (errObj['message'] ?? res.body).toString()
            : res.body;
        throw StateError(msg);
      }
      final expiresSec =
          int.tryParse(map['expiresIn']?.toString() ?? '3600') ?? 3600;
      final session = FirebaseAuthSession(
        uid: map['localId'] as String? ?? _session?.uid ?? '',
        email: map['email'] as String?,
        isAnonymous: anonymous,
        idToken: map['idToken'] as String? ?? '',
        refreshToken:
            map['refreshToken'] as String? ?? _session?.refreshToken ?? '',
        expiresAtUtc: _now().toUtc().add(Duration(seconds: expiresSec)),
      );
      await _saveSession(session);
      _isBusy = false;
      notifyListeners();
      return true;
    } catch (err) {
      _lastError = err.toString();
      _isBusy = false;
      notifyListeners();
      return false;
    }
  }

  Future<String?> ensureValidIdToken() async {
    final cur = _session;
    if (cur == null) return null;
    if (!isConfigured || !cur.isExpiredAt(_now().toUtc())) {
      return cur.idToken;
    }
    final res = await _http.post(
      Uri.parse('$_kSecureTokenBase/token?key=$webApiKey'),
      headers: const <String, String>{'Content-Type': 'application/json'},
      body: jsonEncode(<String, dynamic>{
        'grant_type': 'refresh_token',
        'refresh_token': cur.refreshToken,
      }),
    );
    if (res.statusCode >= 400) {
      await signOut();
      return null;
    }
    final map = jsonDecode(res.body) as Map<String, dynamic>;
    final expiresSec =
        int.tryParse(map['expires_in']?.toString() ?? '3600') ?? 3600;
    final refreshed = FirebaseAuthSession(
      uid: map['user_id'] as String? ?? cur.uid,
      email: cur.email,
      isAnonymous: cur.isAnonymous,
      idToken: map['id_token'] as String? ?? cur.idToken,
      refreshToken: map['refresh_token'] as String? ?? cur.refreshToken,
      expiresAtUtc: _now().toUtc().add(Duration(seconds: expiresSec)),
    );
    await _saveSession(refreshed);
    notifyListeners();
    return refreshed.idToken;
  }

  Future<void> signOut() async {
    await _saveSession(null);
    notifyListeners();
  }

  /// Play Store mandatory self-service account & cloud data wipe:
  /// deletes user's Firestore subcollections + Identity Toolkit account + local session.
  Future<void> deleteAccountAndCloudData({
    FirestoreUserStore? userStore,
    List<String> subcollectionsToWipe = const <String>['sync_records'],
    Future<void> Function()? extraLocalWipe,
  }) async {
    final cur = _session;
    if (cur != null && userStore != null) {
      await userStore.wipeUserSubcollections(
        uid: cur.uid,
        subcollections: subcollectionsToWipe,
      );
    }
    final token = await ensureValidIdToken();
    if (isConfigured && token != null && token != 'offline_token') {
      final res = await _http.post(
        Uri.parse('$_kIdentityBase/accounts:delete?key=$webApiKey'),
        headers: const <String, String>{'Content-Type': 'application/json'},
        body: jsonEncode(<String, dynamic>{'idToken': token}),
      );
      if (res.statusCode >= 400) {
        throw StateError('Failed to delete Firebase account: ${res.body}');
      }
    }
    await _saveSession(null);
    if (extraLocalWipe != null) {
      await extraLocalWipe();
    }
    _deletedAccountCount += 1;
    notifyListeners();
  }
}
