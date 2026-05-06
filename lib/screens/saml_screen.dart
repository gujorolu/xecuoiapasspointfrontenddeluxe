import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import '../constants.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import 'devices_screen.dart';

class SamlScreen extends StatefulWidget {
  const SamlScreen({super.key});

  @override
  State<SamlScreen> createState() => _SamlScreenState();
}

class _SamlScreenState extends State<SamlScreen> {
  String? _samlUrl;
  String? _error;
  bool _configLoading = true;
  bool _handlingAuth = false;

  @override
  void initState() {
    super.initState();
    _fetchSamlConfig();
  }

  Future<void> _fetchSamlConfig() async {
    try {
      final res = await ApiService.getSamlConfig();

      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw Exception(
            'No se pudo obtener la configuración SAML (${res.statusCode})');
      }

      final data = ApiService.decodeBody(res.body);
      final registrationId = data['registrationId']?.toString() ??
          data['id']?.toString() ??
          '';

      if (registrationId.isEmpty) {
        throw Exception(
            'El servidor no devolvió un registrationId SAML válido.');
      }

      setState(() {
        _samlUrl = '$kBaseUrl/saml2/authenticate/$registrationId';
        _configLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = ApiService.errorMessage(e);
        _configLoading = false;
      });
    }
  }

  Future<void> _handleAuthSuccess(InAppWebViewController controller) async {
    if (_handlingAuth) return;
    _handlingAuth = true;

    try {
      final cookieMgr = CookieManager.instance();
      final cookies = await cookieMgr.getCookies(url: WebUri(kBaseUrl));
      final cookieHeader =
          cookies.map((c) => '${c.name}=${c.value}').join('; ');

      await AuthService.saveSamlAuth('', cookieHeader);

      final meRes = await ApiService.getMe();
      String username = '';
      if (meRes.statusCode >= 200 && meRes.statusCode < 300) {
        final data = ApiService.decodeBody(meRes.body);
        username = data['username']?.toString() ??
            data['sub']?.toString() ??
            '';
      }

      await AuthService.saveSamlAuth(username, cookieHeader);

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const DevicesScreen()),
        );
      }
    } catch (e) {
      _handlingAuth = false;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Error al completar SAML: ${ApiService.errorMessage(e)}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  bool _isSuccessUrl(String url) =>
      url.contains('main.html') ||
      url.contains('portal.html') ||
      url.endsWith('/main') ||
      url.endsWith('/portal') ||
      url.contains('/dashboard');

  @override
  Widget build(BuildContext context) {
    if (_configLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Autenticación SAML'),
          backgroundColor: AppColors.background,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline,
                    color: AppColors.error, size: 48),
                const SizedBox(height: 16),
                Text(_error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.error)),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary),
                  child: const Text('Volver'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Autenticación SAML'),
        backgroundColor: AppColors.background,
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppColors.primary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: InAppWebView(
        initialUrlRequest: URLRequest(url: WebUri(_samlUrl!)),
        initialSettings: InAppWebViewSettings(
          javaScriptEnabled: true,
          domStorageEnabled: true,
        ),
        onLoadStop: (controller, url) async {
          final urlStr = url?.toString() ?? '';
          if (_isSuccessUrl(urlStr)) {
            await _handleAuthSuccess(controller);
          }
        },
        onReceivedServerTrustAuthRequest: (controller, challenge) async =>
            ServerTrustAuthResponse(
                action: ServerTrustAuthResponseAction.PROCEED),
      ),
    );
  }
}
