import 'package:shared_preferences/shared_preferences.dart';

/// Persists the Bearer token used by [ApiClient].
class TokenStore {
  TokenStore._();
  static final TokenStore instance = TokenStore._();

  static const _tokenKey = 'elibra_auth_token';

  String? _memoryToken;

  String? get token => _memoryToken;

  bool get hasToken => _memoryToken != null && _memoryToken!.isNotEmpty;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _memoryToken = prefs.getString(_tokenKey);
  }

  Future<void> save(String token) async {
    _memoryToken = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<void> clear() async {
    _memoryToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }
}
