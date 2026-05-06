import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../constants.dart';
import '../theme/app_colors.dart';
import '../models/device_model.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../widgets/device_card.dart';
import '../widgets/primary_button.dart';
import '../widgets/password_dialog.dart';
import 'device_detail_screen.dart';
import 'install_profile_screen.dart';

class DevicesScreen extends StatefulWidget {
  const DevicesScreen({super.key});

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  List<Device> _devices = [];
  bool _loading = true;
  String? _error;
  String? _username;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _username = await AuthService.getUsername();
    if (_username == null) {
      await AuthService.clear();
      if (mounted) Navigator.pushReplacementNamed(context, '/login-sso');
      return;
    }
    await _loadDevices();
  }

  Future<void> _loadDevices() async {
    if (_username == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiService.getDevices(_username!);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw Exception(
            ApiService.decodeBody(res.body)['message']?.toString() ??
                'Error ${res.statusCode}');
      }
      final body = jsonDecode(res.body);
      final List<dynamic> list = body is List ? body : (body['devices'] as List? ?? []);
      setState(() {
        _devices = list
            .whereType<Map<String, dynamic>>()
            .map(Device.fromJson)
            .toList();
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = ApiService.errorMessage(e);
        _loading = false;
      });
    }
  }

  Future<void> _installProfile() async {
    final password = await showPasswordDialog(context);
    if (password == null || password.isEmpty) return;

    try {
      final osInfo = await ApiService.getDeviceOsInfo();
      final res = await ApiService.generateTicket(
        vlan: kDefaultVlan,
        os: osInfo.os,
        version: osInfo.version,
        username: _username!,
        dominio: kDominio,
        password: password,
      );
      if (res.statusCode < 200 || res.statusCode >= 300) {
        final msg = ApiService.decodeBody(res.body)['message']?.toString() ??
            'Error ${res.statusCode}';
        throw Exception(msg);
      }
      // El servidor devuelve la URL del perfil como texto plano.
      // El ticketId es el último segmento de esa URL.
      final profileUrl = res.body.trim();
      if (profileUrl.isEmpty) throw Exception('El servidor no devolvió una URL válida.');

      if (!mounted) return;
      final shouldRefresh = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => InstallProfileScreen(
            profileUrl: profileUrl,
            autoStart: Platform.isIOS,
          ),
        ),
      );
      if (shouldRefresh == true && mounted) _loadDevices();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ApiService.errorMessage(e)),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _logout() async {
    final authType = await AuthService.getAuthType();
    if (authType == 'google') await GoogleSignIn().signOut();
    await AuthService.clear();
    if (mounted) Navigator.pushReplacementNamed(context, '/login-sso');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Mis dispositivos',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.inkPrimary,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: GestureDetector(
              onTap: _logout,
              child: const Icon(
                Icons.logout,
                color: AppColors.inkSecondary,
                size: 22,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: _buildBody()),
          Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            decoration: const BoxDecoration(
              color: AppColors.background,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: PrimaryButton(
              label: 'Instalar perfil WiFi',
              onPressed: _installProfile,
              icon: const Icon(Icons.add, size: 20, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off, color: AppColors.inkMuted, size: 48),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.inkSecondary),
              ),
              const SizedBox(height: 24),
              TextButton(
                onPressed: _loadDevices,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    if (_devices.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadDevices,
        child: ListView(
          children: const [
            SizedBox(height: 80),
            _EmptyState(),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadDevices,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        itemCount: _devices.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final device = _devices[index];
          return DeviceCard(
            device: device,
            onTap: () async {
              final refreshed = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => DeviceDetailScreen(
                    device: device,
                    username: _username!,
                  ),
                ),
              );
              if (refreshed == true) _loadDevices();
            },
          );
        },
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.devices,
                color: AppColors.primary,
                size: 36,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Sin dispositivos',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.inkPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Aún no tienes dispositivos registrados.\nInstala tu primer perfil WiFi.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.inkSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
