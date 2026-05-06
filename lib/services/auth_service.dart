import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const _tokenKey    = 'dbToken';
  static const _usernameKey = 'dbUsername';
  static const _authTypeKey = 'authType';
  static const _cookieKey   = 'samlCookie';

  static Future<void> saveTokenAuth({
    required String token,
    required String username,
    required String authType,
  }) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_tokenKey, token);
    await p.setString(_usernameKey, username);
    await p.setString(_authTypeKey, authType);
    await p.remove(_cookieKey);
  }

  static Future<void> saveSamlAuth(String username, String cookieHeader) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_usernameKey, username);
    await p.setString(_authTypeKey, 'saml');
    await p.setString(_cookieKey, cookieHeader);
    await p.remove(_tokenKey);
  }

  static Future<String?> getToken() async =>
      (await SharedPreferences.getInstance()).getString(_tokenKey);

  static Future<String?> getUsername() async =>
      (await SharedPreferences.getInstance()).getString(_usernameKey);

  static Future<String?> getAuthType() async =>
      (await SharedPreferences.getInstance()).getString(_authTypeKey);

  static Future<String?> getSamlCookie() async =>
      (await SharedPreferences.getInstance()).getString(_cookieKey);

  static Future<bool> canEditLabels() async => true;

  static Future<bool> isAuthenticated() async {
    final p = await SharedPreferences.getInstance();
    final username = p.getString(_usernameKey);
    final token    = p.getString(_tokenKey);
    final cookie   = p.getString(_cookieKey);
    return username != null && (token != null || cookie != null);
  }

  static Future<void> clear() async =>
      (await SharedPreferences.getInstance()).clear();
}
