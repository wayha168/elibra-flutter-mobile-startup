import 'package:elibra_app/core/auth/token_store.dart';
import 'package:elibra_app/core/network/api_client.dart';
import 'package:elibra_app/core/network/api_constants.dart';
import 'package:elibra_app/core/network/api_exception.dart';

class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    this.name,
  });

  final String id;
  final String email;
  final String? name;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] ?? json['uuid'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      name: json['name']?.toString() ?? json['full_name']?.toString(),
    );
  }
}

class AuthResult {
  const AuthResult({
    required this.token,
    this.user,
  });

  final String token;
  final AuthUser? user;
}

/// Auth helpers on top of [ApiClient].
class AuthApi {
  AuthApi._();
  static final AuthApi instance = AuthApi._();

  final _api = ApiClient.instance;
  final _tokens = TokenStore.instance;

  bool get isLoggedIn => _tokens.hasToken;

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

    final data = _asMap(response.data);
    final token = _extractToken(data);
    if (token == null || token.isEmpty) {
      throw ApiException(
        message: 'Login succeeded but no token was returned.',
        statusCode: response.statusCode,
      );
    }

    await _tokens.save(token);

    final userJson = data['user'] ?? data['data'];
    AuthUser? user;
    if (userJson is Map) {
      user = AuthUser.fromJson(Map<String, dynamic>.from(userJson));
    }

    return AuthResult(token: token, user: user);
  }

  Future<AuthUser?> me() async {
    final response = await _api.get(ApiConstants.me);
    final data = _asMap(response.data);
    final userJson = data['user'] ?? data['data'] ?? data;
    if (userJson is Map) {
      return AuthUser.fromJson(Map<String, dynamic>.from(userJson));
    }
    return null;
  }

  Future<void> logout() async {
    try {
      await _api.post(ApiConstants.logout);
    } on ApiException {
      // Still clear local session even if the server call fails.
    } finally {
      await _tokens.clear();
    }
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
