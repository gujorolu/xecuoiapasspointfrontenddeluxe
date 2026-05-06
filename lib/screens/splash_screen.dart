import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../services/auth_service.dart';
import '../widgets/xecuoia_logo.dart';
import '../widgets/primary_button.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _checking = false;

  Future<void> _onStart() async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      final authenticated = await AuthService.isAuthenticated();
      if (!mounted) return;
      if (authenticated) {
        Navigator.pushReplacementNamed(context, '/devices');
      } else {
        Navigator.pushReplacementNamed(context, '/login-sso');
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(flex: 2),
              const XecuoiaLogo(),
              const Spacer(flex: 3),
              PrimaryButton(
                label: 'Iniciar',
                onPressed: _onStart,
                isLoading: _checking,
              ),
              const SizedBox(height: 28),
              const Text(
                'v2.1.0 · Hotspot 2.0 · Passpoint®',
                style: TextStyle(
                  color: AppColors.inkMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0.3,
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
