import 'dart:io';
import 'dart:math' show pi;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../constants.dart';
import '../theme/app_colors.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../widgets/xecuoia_logo.dart';
import 'login_email_screen.dart';
import 'saml_screen.dart';

class LoginSsoScreen extends StatefulWidget {
  const LoginSsoScreen({super.key});

  @override
  State<LoginSsoScreen> createState() => _LoginSsoScreenState();
}

class _LoginSsoScreenState extends State<LoginSsoScreen> {
  bool _googleLoading = false;
  String? _googleError;

  Future<void> _loginGoogle() async {
    if (_googleLoading) return;
    setState(() {
      _googleLoading = true;
      _googleError = null;
    });
    try {
      final gsi = GoogleSignIn(
        serverClientId: kGoogleWebClientId,
        clientId: (Platform.isIOS || Platform.isMacOS) ? kGoogleIosClientId : null,
        scopes: const ['email', 'profile'],
      );
      // Forzar selector de cuenta en cada intento de login.
      await gsi.signOut();
      final account = await gsi.signIn();
      if (account == null) {
        setState(() => _googleLoading = false);
        return;
      }
      final auth = await account.authentication;
      final idToken = auth.idToken;
      if (idToken == null) throw Exception('No se obtuvo el token de Google.');

      final res = await ApiService.loginGoogle(idToken);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        final msg = ApiService.decodeBody(res.body)['message']?.toString() ??
            'Error ${res.statusCode}';
        throw Exception(msg);
      }
      final data = ApiService.decodeBody(res.body);
      final token = data['token']?.toString() ??
          data['access_token']?.toString() ??
          '';
      final username = data['username']?.toString() ??
          data['sub']?.toString() ??
          account.email;

      await AuthService.saveTokenAuth(
          token: token, username: username, authType: 'google');

      if (mounted) {
        Navigator.pushReplacementNamed(context, '/devices');
      }
    } catch (e) {
      setState(() {
        _googleLoading = false;
        _googleError = _parseGoogleError(e);
      });
    }
  }

  String? _parseGoogleError(Object e) {
    if (e is PlatformException) {
      switch (e.code) {
        case 'sign_in_cancelled':
          return null;
        case 'sign_in_failed':
          final msg = e.message ?? '';
          if (msg.contains('12501')) return null; // cancelado por el usuario
          if (msg.contains('12500')) {
            return 'Esta cuenta de Google no está autorizada. '
                'Por favor usa tu cuenta corporativa.';
          }
          if (msg.contains('7') || msg.contains('network')) {
            return 'Sin conexión. Verifica tu red e inténtalo de nuevo.';
          }
          return 'No se pudo iniciar sesión con Google. Inténtalo de nuevo.';
        case 'network_error':
          return 'Sin conexión. Verifica tu red e inténtalo de nuevo.';
      }
    }
    return ApiService.errorMessage(e);
  }

  void _openCredentials(String authType) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LoginEmailScreen(authType: authType),
      ),
    );
  }

  void _openSaml() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SamlScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 32),
              const XecuoiaLogo(),
              const SizedBox(height: 28),
              _AuthButton(
                icon: _IconBox(
                  color: const Color(0xFF7C3AED),
                  child: const Icon(Icons.storage_rounded,
                      color: Colors.white, size: 18),
                ),
                label: 'Credenciales BD local',
                subtitle: 'Usuario y contraseña en base de datos',
                onPressed: () => _openCredentials('db'),
              ),
              const SizedBox(height: 10),
              _AuthButton(
                icon: _IconBox(
                  color: const Color(0xFF0078D4),
                  child: const Icon(Icons.account_tree_rounded,
                      color: Colors.white, size: 18),
                ),
                label: 'Active Directory (LDAP)',
                subtitle: 'Directorio corporativo',
                onPressed: () => _openCredentials('ldap'),
              ),
              const SizedBox(height: 10),
              _AuthButton(
                icon: const _GoogleColoredG(),
                label: 'Google SAML',
                subtitle: 'Cuenta corporativa / empresarial',
                badge: 'SAML',
                onPressed: _openSaml,
              ),
              const SizedBox(height: 10),
              _AuthButton(
                icon: const _GoogleColoredG(),
                label: 'Google OAuth 2.0',
                subtitle: 'Cuenta personal de Google',
                badge: 'OAuth2',
                onPressed: _googleLoading ? null : _loginGoogle,
                isLoading: _googleLoading,
              ),
              if (_googleError != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.errorLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline,
                          color: AppColors.error, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _googleError!,
                          style: const TextStyle(
                              color: AppColors.error, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 28),
              GestureDetector(
                onTap: () {},
                child: RichText(
                  textAlign: TextAlign.center,
                  text: const TextSpan(
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.inkSecondary,
                    ),
                    children: [
                      TextSpan(text: '¿Problemas para entrar? '),
                      TextSpan(
                        text: 'Contactar soporte',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Auth button ───────────────────────────────────────────────────────────────

class _AuthButton extends StatelessWidget {
  final Widget icon;
  final String label;
  final String subtitle;
  final String? badge;
  final VoidCallback? onPressed;
  final bool isLoading;

  const _AuthButton({
    required this.icon,
    required this.label,
    required this.subtitle,
    this.badge,
    this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF3C4043),
        elevation: 0,
        minimumSize: const Size(double.infinity, 62),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border, width: 1.5),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      child: Row(
        children: [
          isLoading
              ? const SizedBox(
                  width: 34,
                  height: 34,
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                )
              : icon,
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          if (badge != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                badge!,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Icon box (BD / LDAP) ──────────────────────────────────────────────────────

class _IconBox extends StatelessWidget {
  final Color color;
  final Widget child;

  const _IconBox({required this.color, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Center(child: child),
    );
  }
}

// ── Google "G" con colores oficiales ─────────────────────────────────────────

class _GoogleColoredG extends StatelessWidget {
  const _GoogleColoredG();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFFDFE1E5)),
      ),
      child: Center(
        child: CustomPaint(
          size: const Size(20, 20),
          painter: _GoogleGPainter(),
        ),
      ),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final strokeW = size.width * 0.27;
    final arcR = size.width * 0.5 - strokeW / 2;

    void arc(Color color, double startDeg, double sweepDeg) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: arcR),
        startDeg * pi / 180,
        sweepDeg * pi / 180,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.butt,
      );
    }

    // Ángulos en el canvas de Flutter: 0° = derecha, sentido horario.
    // Hueco en el lado derecho: de 340° a 20° (40° sin arco, donde va la barra).
    // Blue: upper-left → top → upper-right
    arc(const Color(0xFF4285F4), 210, 130); // 210° → 340°
    // Red: upper-right tip
    arc(const Color(0xFFEA4335), 20, 40);   // 20° → 60°
    // Yellow: lower-right → bottom
    arc(const Color(0xFFFBBC05), 60, 95);   // 60° → 155°
    // Green: lower-left
    arc(const Color(0xFF34A853), 155, 55);  // 155° → 210°

    // Barra horizontal de la G (azul), desde el centro hacia la derecha
    canvas.drawLine(
      Offset(c.dx, c.dy),
      Offset(c.dx + arcR + strokeW / 2, c.dy),
      Paint()
        ..color = const Color(0xFF4285F4)
        ..strokeWidth = strokeW * 0.82
        ..strokeCap = StrokeCap.square,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
