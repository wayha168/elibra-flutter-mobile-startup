import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:elibra_app/core/auth/token_store.dart';
import 'package:elibra_app/core/library/library_store.dart';
import 'package:elibra_app/core/library/playlist_store.dart';
import 'package:elibra_app/core/network/api_client.dart';
import 'package:elibra_app/core/network/api_constants.dart';
import 'package:elibra_app/core/network/api_exception.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Matches backend login `data.user` payload.
class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    this.name,
    this.googleId,
    this.roleId,
    this.roleName,
    this.emailVerifiedAt,
    this.status,
    this.profileImageId,
    this.userSubscribe = false,
    this.trialEndsAt,
    this.stripeCustomerId,
    this.lastSeenAt,
    this.createdAt,
    this.updatedAt,
    // this.paywayAccount,
    // this.bakongAccount,
  });

  final String id;
  final String email;
  final String? name;
  final String? googleId;
  final String? roleId;
  final String? roleName;
  final String? emailVerifiedAt;
  final String? status;
  final String? profileImageId;
  final bool userSubscribe;
  final String? trialEndsAt;
  final String? stripeCustomerId;
  final String? lastSeenAt;
  final String? createdAt;
  final String? updatedAt;
  // final String? paywayAccount;
  // final String? bakongAccount;

  String get displayName {
    final n = name?.trim();
    if (n != null && n.isNotEmpty) return n;
    final at = email.indexOf('@');
    if (at > 0) return email.substring(0, at);
    return email;
  }

  String get initial {
    final source = displayName;
    return source.isEmpty ? 'U' : source[0].toUpperCase();
  }

  /// True when this account is allowed in the reader FE app.
  bool get isUserRole {
    final nameKey = roleName?.trim().toLowerCase();
    final idKey = roleId?.trim().toLowerCase();

    if (nameKey != null && nameKey.isNotEmpty) {
      if (ApiConstants.blockedRoleNames.contains(nameKey)) return false;
      if (ApiConstants.userRoleNames.contains(nameKey)) return true;
    }

    if (idKey != null && idKey.isNotEmpty) {
      if (ApiConstants.blockedRoleNames.contains(idKey)) return false;
      if (ApiConstants.userRoleNames.contains(idKey)) return true;
    }

    // If API only sends an opaque role_id UUID with no role name,
    // allow login (backend should already scope tokens). Block only
    // when we can positively identify a non-user role.
    if (nameKey == null || nameKey.isEmpty) return true;
    return false;
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    String? roleName;
    final role = json['role'];
    if (role is Map) {
      roleName = (role['role'] ??
              role['name'] ??
              role['slug'] ??
              role['code'] ??
              role['title'])
          ?.toString();
    } else if (role is String) {
      roleName = role;
    } else if (json['role_name'] != null) {
      roleName = json['role_name'].toString();
    }

    return AuthUser(
      id: (json['id'] ?? json['uuid'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      name: json['name']?.toString(),
      googleId: json['google_id']?.toString(),
      roleId: json['role_id']?.toString(),
      roleName: roleName,
      emailVerifiedAt: json['email_verified_at']?.toString(),
      status: json['status']?.toString(),
      profileImageId: json['profile_image_id']?.toString(),
      userSubscribe: _asBool(json['user_subscribe']),
      trialEndsAt: json['trial_ends_at']?.toString(),
      stripeCustomerId: json['stripe_customer_id']?.toString(),
      lastSeenAt: json['last_seen_at']?.toString(),
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
      // paywayAccount: json['payway_account']?.toString(),
      // bakongAccount: json['bakong_account']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'name': name,
        'google_id': googleId,
        'role_id': roleId,
        'role_name': roleName,
        'email_verified_at': emailVerifiedAt,
        'status': status,
        'profile_image_id': profileImageId,
        'user_subscribe': userSubscribe,
        'trial_ends_at': trialEndsAt,
        'stripe_customer_id': stripeCustomerId,
        'last_seen_at': lastSeenAt,
        'created_at': createdAt,
        'updated_at': updatedAt,
        // 'payway_account': paywayAccount,
        // 'bakong_account': bakongAccount,
      };

  static bool _asBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final v = value.toLowerCase();
      return v == 'true' || v == '1' || v == 'yes';
    }
    return false;
  }
}

class AuthResult {
  const AuthResult({
    required this.token,
    required this.user,
    this.message,
  });

  final String token;
  final AuthUser user;
  final String? message;
}

/// Auth helpers on top of [ApiClient].
class AuthApi extends ChangeNotifier {
  AuthApi._();
  static final AuthApi instance = AuthApi._();

  static const _userKey = 'elibra_auth_user';

  final _api = ApiClient.instance;
  final _tokens = TokenStore.instance;

  AuthUser? _currentUser;
  bool _refreshing = false;

  bool get isLoggedIn => _tokens.hasToken;

  AuthUser? get currentUser => _currentUser;

  bool get isRefreshing => _refreshing;

  Future<void> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final map = jsonDecode(raw);
      if (map is Map) {
        _currentUser = AuthUser.fromJson(Map<String, dynamic>.from(map));
      }
    } catch (_) {
      // ignore corrupt cache
    }
  }

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final response = await _api.post(
      ApiConstants.login,
      data: {
        'email': email,
        'password': password,
      },
    );

    return _persistAuthResponse(
      response.data,
      statusCode: response.statusCode,
      missingTokenMessage: 'Login succeeded but no token was returned.',
      missingUserMessage: 'Login succeeded but user data was missing.',
    );
  }

  /// `POST /v1/register` — reader signup; same session shape as login.
  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final response = await _api.post(
      ApiConstants.register,
      data: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );

    return _persistAuthResponse(
      response.data,
      statusCode: response.statusCode,
      missingTokenMessage: 'Account created but no token was returned.',
      missingUserMessage: 'Account created but user data was missing.',
    );
  }

  /// Optional `POST /v1/create-account` — `role`: `user` | `author` only.
  Future<AuthResult> createAccount({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    String role = 'user',
    String? bio,
  }) async {
    final roleKey = role.trim().toLowerCase();
    if (roleKey != 'user' && roleKey != 'author') {
      throw ApiException(
        message: 'Role must be user or author.',
        statusCode: 422,
      );
    }

    final response = await _api.post(
      ApiConstants.createAccount,
      data: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
        'role': roleKey,
        if (roleKey == 'author' && bio != null && bio.trim().isNotEmpty)
          'bio': bio.trim(),
      },
    );

    return _persistAuthResponse(
      response.data,
      statusCode: response.statusCode,
      missingTokenMessage: 'Account created but no token was returned.',
      missingUserMessage: 'Account created but user data was missing.',
    );
  }

  /// `GET /auth/google/config` → `{ data: { client_id } }`
  Future<String?> fetchGoogleClientId() async {
    try {
      final response = await _api.get(ApiConstants.googleConfig);
      final root = _asMap(response.data);
      final data = root['data'] is Map
          ? Map<String, dynamic>.from(root['data'] as Map)
          : root;
      return (data['client_id'] ?? data['clientId'])?.toString();
    } on ApiException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 405) return null;
      rethrow;
    }
  }

  /// `POST /auth/google` with OAuth code or ID token / credential.
  Future<AuthResult> loginWithGoogle({
    String? code,
    String? redirectUri,
    String? credential,
    String? idToken,
  }) async {
    final response = await _api.post(
      ApiConstants.googleAuth,
      data: {
        if (code != null && code.isNotEmpty) 'code': code,
        if (redirectUri != null && redirectUri.isNotEmpty) ...{
          'redirectUri': redirectUri,
          'redirect_uri': redirectUri,
        },
        if (credential != null && credential.isNotEmpty) 'credential': credential,
        if (idToken != null && idToken.isNotEmpty) 'id_token': idToken,
      },
    );

    return _persistAuthResponse(
      response.data,
      statusCode: response.statusCode,
      missingTokenMessage: 'Google sign-in succeeded but no token was returned.',
      missingUserMessage: 'Google sign-in succeeded but user data was missing.',
    );
  }

  Future<AuthResult> _persistAuthResponse(
    dynamic body, {
    int? statusCode,
    required String missingTokenMessage,
    required String missingUserMessage,
  }) async {
    final root = _asMap(body);
    final message = root['message']?.toString();
    final payload = _loginPayload(root);

    final token = _extractToken(payload) ?? _extractToken(root);
    if (token == null || token.isEmpty) {
      throw ApiException(
        message: missingTokenMessage,
        statusCode: statusCode,
      );
    }

    final userJson = payload['user'] ?? root['user'];
    if (userJson is! Map) {
      throw ApiException(
        message: missingUserMessage,
        statusCode: statusCode,
      );
    }

    final user = AuthUser.fromJson(Map<String, dynamic>.from(userJson));

    if (!user.isUserRole) {
      await _tokens.clear();
      throw ApiException(
        message:
            'This app is for library users only. Admin accounts cannot sign in here.',
        statusCode: 403,
      );
    }

    final status = user.status?.toLowerCase();
    if (status != null &&
        status.isNotEmpty &&
        status != 'active' &&
        status != '1' &&
        status != 'enabled') {
      await _tokens.clear();
      throw ApiException(
        message: 'Your account is not active. Contact support.',
        statusCode: 403,
      );
    }

    await _tokens.save(token);
    await _persistUser(user);
    await PlaylistStore.instance.load(accountId: user.id, force: true);
    await LibraryStore.instance.setSubscribed(user.userSubscribe);
    // Wait so purchased books are ready when Home/Library first paint.
    try {
      await LibraryStore.instance.syncFromApi();
    } catch (_) {
      // Non-blocking — library tab can retry.
    }

    return AuthResult(token: token, user: user, message: message);
  }

  Future<AuthUser?> me() async {
    _refreshing = true;
    notifyListeners();
    try {
      final response = await _api.get(ApiConstants.me);
      final root = _asMap(response.data);
      final payload = _loginPayload(root);
      final userJson = _extractUserMap(payload) ??
          _extractUserMap(root) ??
          (payload.containsKey('email') || payload.containsKey('id')
              ? payload
              : null);
      if (userJson == null) return null;

      final user = AuthUser.fromJson(userJson);
      if (!user.isUserRole) {
        await logout();
        throw ApiException(
          message: 'This app is for library users only.',
          statusCode: 403,
        );
      }
      await _persistUser(user);
      await LibraryStore.instance.setSubscribed(user.userSubscribe);
      // ignore: unawaited_futures
      LibraryStore.instance.syncFromApi();
      return user;
    } finally {
      _refreshing = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    try {
      await _api.post(ApiConstants.logout);
    } on ApiException {
      // Still clear local session even if the server call fails.
    } finally {
      _currentUser = null;
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_userKey);
      await _tokens.clear();
      await PlaylistStore.instance.load(accountId: null, force: true);
      await LibraryStore.instance.clearSessionData();
      notifyListeners();
    }
  }

  Future<void> _persistUser(AuthUser user) async {
    _currentUser = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
    notifyListeners();
  }

  static Map<String, dynamic>? _extractUserMap(Map<String, dynamic> map) {
    final user = map['user'];
    if (user is Map) return Map<String, dynamic>.from(user);
    return null;
  }

  /// Prefer `data: { user, token }` shape from the API.
  static Map<String, dynamic> _loginPayload(Map<String, dynamic> root) {
    final nested = root['data'];
    if (nested is Map) return Map<String, dynamic>.from(nested);
    return root;
  }

  static Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  static String? _extractToken(Map<String, dynamic> data) {
    final direct = data['token'] ??
        data['access_token'] ??
        data['accessToken'];
    if (direct != null) return direct.toString();

    final nested = data['data'];
    if (nested is Map) {
      final token = nested['token'] ??
          nested['access_token'] ??
          nested['accessToken'];
      if (token != null) return token.toString();
    }
    return null;
  }
}
