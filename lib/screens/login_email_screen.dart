import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../widgets/primary_button.dart';

class LoginEmailScreen extends StatefulWidget {
  final String authType;

  const LoginEmailScreen({super.key, required this.authType});

  @override
  State<LoginEmailScreen> createState() => _LoginEmailScreenState();
}

class _LoginEmailScreenState extends State<LoginEmailScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _error;

  bool get _isDb => widget.authType == 'db';

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    if (username.isEmpty || password.isEmpty) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final res = _isDb
          ? await ApiService.loginDb(username, password)
          : await ApiService.loginLdap(username, password);

      if (res.statusCode < 200 || res.statusCode >= 300) {
        final msg = ApiService.decodeBody(res.body)['message']?.toString() ??
            'Error ${res.statusCode}';
        throw Exception(msg);
      }

      final data = ApiService.decodeBody(res.body);
      final token = data['token']?.toString() ??
          data['access_token']?.toString() ??
          '';
      final savedUsername = data['username']?.toString() ??
          data['sub']?.toString() ??
          username;

      await AuthService.saveTokenAuth(
        token: token,
        username: savedUsername,
        authType: widget.authType,
      );

      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/devices');
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = ApiService.errorMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _isDb ? 'Base de datos\nlocal' : 'Active Directory\n(LDAP)';
    final subtitle = _isDb
        ? 'Ingresa tus credenciales de base de datos.'
        : 'Ingresa tus credenciales corporativas.';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              _BackButton(onTap: () => Navigator.pop(context)),
              const SizedBox(height: 32),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkPrimary,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.inkSecondary,
                ),
              ),
              const SizedBox(height: 32),
              const _FieldLabel(label: 'Usuario'),
              const SizedBox(height: 8),
              TextField(
                controller: _usernameController,
                keyboardType: TextInputType.text,
                autocorrect: false,
                textInputAction: TextInputAction.next,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.inkPrimary,
                ),
                decoration: const InputDecoration(
                  hintText: 'tu.usuario',
                  prefixIcon: Icon(Icons.person_outline,
                      color: AppColors.inkMuted, size: 20),
                ),
              ),
              const SizedBox(height: 16),
              const _FieldLabel(label: 'Contraseña'),
              const SizedBox(height: 8),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _handleLogin(),
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.inkPrimary,
                ),
                decoration: InputDecoration(
                  hintText: '••••••••',
                  prefixIcon: const Icon(Icons.lock_outline,
                      color: AppColors.inkMuted, size: 20),
                  suffixIcon: GestureDetector(
                    onTap: () => setState(
                        () => _obscurePassword = !_obscurePassword),
                    child: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: AppColors.inkMuted,
                      size: 20,
                    ),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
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
                          _error!,
                          style: const TextStyle(
                              color: AppColors.error, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 32),
              PrimaryButton(
                label: 'Ingresar',
                onPressed: _handleLogin,
                isLoading: _isLoading,
              ),
              const SizedBox(height: 28),
              Center(
                child: GestureDetector(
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
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String label;
  const _FieldLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppColors.inkPrimary,
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  final VoidCallback onTap;
  const _BackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: const Icon(
          Icons.arrow_back_ios_new,
          color: AppColors.primary,
          size: 16,
        ),
      ),
    );
  }
}
