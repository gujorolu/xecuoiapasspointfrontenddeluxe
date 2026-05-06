import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../app_navigator.dart';
import '../constants.dart';
import 'auth_service.dart';

class ApiService {
  // IOClient with SSL bypass for enterprise self-signed certificates.
  // Remove badCertificateCallback once the backend has a CA-signed cert.
  static final http.Client _client = IOClient(
    HttpClient()..badCertificateCallback = (cert, host, port) => true,
  );

  static Future<Map<String, String>> _authHeaders() async {
    final token = await AuthService.getToken();
    if (token != null) return {'Authorization': 'Bearer $token'};
    final cookie = await AuthService.getSamlCookie();
    if (cookie != null) return {'Cookie': cookie};
    return {};
  }

  // Verifica si la respuesta es 401 y redirige al login limpiando la sesión.
  static Future<http.Response> _guard(Future<http.Response> call) async {
    final res = await call;
    if (res.statusCode == 401) {
      await AuthService.clear();
      navigatorKey.currentState
          ?.pushNamedAndRemoveUntil('/login-sso', (_) => false);
      throw Exception('Sesión expirada. Por favor inicia sesión de nuevo.');
    }
    return res;
  }

  // ── Auth ──────────────────────────────────────────────────────────────────

  static Future<http.Response> loginDb(String username, String password) =>
      _client.post(
        Uri.parse('$kBaseUrl/api/auth/logindb'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username, 'password': password}),
      ).timeout(kApiTimeout);

  static Future<http.Response> loginLdap(String username, String password) =>
      _client.post(
        Uri.parse('$kBaseUrl/api/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username, 'password': password}),
      ).timeout(kApiTimeout);

  static Future<http.Response> loginGoogle(String idToken) => _client.post(
        Uri.parse('$kBaseUrl/api/auth/google'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'token': idToken}),
      ).timeout(kApiTimeout);

  // ── Session ───────────────────────────────────────────────────────────────

  static Future<http.Response> getMe() async => _guard(
        _client
            .get(Uri.parse('$kBaseUrl/api/v1/me'), headers: await _authHeaders())
            .timeout(kApiTimeout),
      );

  static Future<http.Response> getSamlConfig() =>
      _client.get(Uri.parse('$kBaseUrl/api/v1/saml/config')).timeout(kApiTimeout);

  static Future<http.Response> downloadFile(String url) =>
      _client.get(Uri.parse(url)).timeout(kApiTimeout);

  // ── Devices ───────────────────────────────────────────────────────────────

  static Future<http.Response> getDevices(String username) async => _guard(
        _client
            .get(
              Uri.parse('$kBaseUrl/api/v1/devices/${Uri.encodeComponent(username)}'),
              headers: await _authHeaders(),
            )
            .timeout(kApiTimeout),
      );

  static Future<http.Response> enableDevice(
          String username, String deviceId, String password) async =>
      _guard(
        _client
            .post(
              Uri.parse('$kBaseUrl/api/v1/access/enable'
                  '/${Uri.encodeComponent(username)}'
                  '/device/${Uri.encodeComponent(deviceId)}'),
              headers: {'X-User-Password': password, ...await _authHeaders()},
            )
            .timeout(kApiTimeout),
      );

  static Future<http.Response> revokeDevice(
          String username, String deviceId, String password) async =>
      _guard(
        _client
            .post(
              Uri.parse('$kBaseUrl/api/v1/access/revoke'
                  '/${Uri.encodeComponent(username)}'
                  '/device/${Uri.encodeComponent(deviceId)}'),
              headers: {'X-User-Password': password, ...await _authHeaders()},
            )
            .timeout(kApiTimeout),
      );

  static Future<http.Response> deleteDevice(
          String deviceId, String password) async =>
      _guard(
        _client
            .delete(
              Uri.parse('$kBaseUrl/api/v1/devices/${Uri.encodeComponent(deviceId)}'),
              headers: {'X-User-Password': password, ...await _authHeaders()},
            )
            .timeout(kApiTimeout),
      );

  static Future<http.Response> editDevice(
          String username, String deviceId, String label, String password) async =>
      _guard(
        _client
            .put(
              Uri.parse('$kBaseUrl/api/v1/access/devices'
                  '/${Uri.encodeComponent(username)}'
                  '/device/${Uri.encodeComponent(deviceId)}'),
              headers: {
                'Content-Type': 'application/json',
                'X-User-Password': password,
                ...await _authHeaders(),
              },
              body: jsonEncode({'label': label}),
            )
            .timeout(kApiTimeout),
      );

  // ── Ticket ────────────────────────────────────────────────────────────────

  static Future<http.Response> generateTicket({
    required String vlan,
    required String os,
    required String version,
    required String username,
    required String dominio,
    required String password,
  }) async =>
      _guard(
        _client
            .post(
              Uri.parse('$kBaseUrl/api/v1/ticket'),
              headers: {
                'Content-Type': 'application/json',
                'X-User-Password': password,
                ...await _authHeaders(),
              },
              body: jsonEncode({
                'vlan': vlan,
                'os': os,
                'version': version,
                'username': username,
                'dominio': dominio,
              }),
            )
            .timeout(kApiTimeout),
      );

  // ── Device OS info ────────────────────────────────────────────────────────

  static Future<({String os, String version})> getDeviceOsInfo() async {
    final info = DeviceInfoPlugin();
    try {
      if (Platform.isAndroid) {
        final d = await info.androidInfo;
        return (os: 'Android', version: d.version.release);
      } else if (Platform.isIOS) {
        final d = await info.iosInfo;
        return (os: 'iOS', version: d.systemVersion);
      } else if (Platform.isWindows) {
        final d = await info.windowsInfo;
        return (os: 'Windows', version: '${d.majorVersion}.${d.minorVersion}');
      } else if (Platform.isMacOS) {
        final d = await info.macOsInfo;
        return (os: 'MacOS', version: '${d.majorVersion}.${d.minorVersion}');
      }
    } catch (_) {}
    return (os: 'Unknown', version: 'N/A');
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  static Map<String, dynamic> decodeBody(String body) {
    try {
      final d = jsonDecode(body);
      if (d is Map<String, dynamic>) return d;
    } catch (_) {}
    return {};
  }

  static String errorMessage(Object error, {http.Response? response}) {
    if (error is TimeoutException) {
      return 'El servidor no respondió (tiempo agotado).';
    }
    if (error is SocketException) return 'Sin conexión. Verifica tu red.';
    if (response != null) {
      final body = decodeBody(response.body);
      final msg = body['message'] as String?;
      if (msg != null && msg.isNotEmpty) return msg;
      return 'Error ${response.statusCode}: ${response.reasonPhrase ?? "sin detalle"}';
    }
    return error.toString().replaceFirst('Exception: ', '');
  }
}
