import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../models/device_model.dart';
import '../services/api_service.dart';
import '../widgets/password_dialog.dart';
import '../widgets/label_dialog.dart';

class DeviceDetailScreen extends StatefulWidget {
  final Device device;
  final String username;

  const DeviceDetailScreen({
    super.key,
    required this.device,
    required this.username,
  });

  @override
  State<DeviceDetailScreen> createState() => _DeviceDetailScreenState();
}

class _DeviceDetailScreenState extends State<DeviceDetailScreen> {
  bool _loading = false;

  IconData _iconForOs(String os) {
    final lower = os.toLowerCase();
    if (lower.contains('windows')) return Icons.laptop_windows;
    if (lower.contains('mac') || lower.contains('macos')) return Icons.laptop_mac;
    if (lower.contains('ios')) return Icons.phone_iphone;
    if (lower.contains('android')) return Icons.android;
    if (lower.contains('linux')) return Icons.computer;
    return Icons.devices;
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      await action();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ApiService.errorMessage(e)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _enableDevice() async {
    final password = await showPasswordDialog(context);
    if (password == null || password.isEmpty) return;
    await _run(() async {
      final res = await ApiService.enableDevice(
          widget.username, widget.device.deviceId, password);
      _checkResponse(res);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Dispositivo habilitado'),
            backgroundColor: AppColors.green600,
          ),
        );
        Navigator.pop(context, true);
      }
    });
  }

  Future<void> _revokeDevice() async {
    final password = await showPasswordDialog(context);
    if (password == null || password.isEmpty) return;
    await _run(() async {
      final res = await ApiService.revokeDevice(
          widget.username, widget.device.deviceId, password);
      _checkResponse(res);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Dispositivo revocado')),
        );
        Navigator.pop(context, true);
      }
    });
  }

  Future<void> _deleteDevice() async {
    final confirmed = await _showDeleteConfirm();
    if (!confirmed) return;
    if (!mounted) return;
    final password = await showPasswordDialog(context);
    if (password == null || password.isEmpty) return;
    await _run(() async {
      final res =
          await ApiService.deleteDevice(widget.device.deviceId, password);
      _checkResponse(res);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Dispositivo eliminado')),
        );
        Navigator.pop(context, true);
      }
    });
  }

  Future<void> _editLabel() async {
    final label =
        await showLabelDialog(context, widget.device.label ?? '');
    if (label == null) return;
    if (!mounted) return;
    final password = await showPasswordDialog(context);
    if (password == null || password.isEmpty) return;
    await _run(() async {
      final res = await ApiService.editDevice(
          widget.username, widget.device.deviceId, label, password);
      _checkResponse(res);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Etiqueta actualizada'),
            backgroundColor: AppColors.green600,
          ),
        );
        Navigator.pop(context, true);
      }
    });
  }

  void _checkResponse(dynamic res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final msg = ApiService.decodeBody(res.body)['message']?.toString() ??
          'Error ${res.statusCode}';
      throw Exception(msg);
    }
  }

  Future<bool> _showDeleteConfirm() async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Eliminar dispositivo'),
            content: const Text(
                '¿Seguro que deseas eliminar este dispositivo? Esta acción no se puede deshacer.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: Colors.white),
                child: const Text('Eliminar'),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    final device = widget.device;
    final displayName =
        device.label?.isNotEmpty == true ? device.label! : device.deviceType;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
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
                  ),
                  const SizedBox(width: 16),
                  const Text(
                    'Detalle del dispositivo',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    // Header card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              _iconForOs(device.operatingSystem),
                              color: AppColors.inkSecondary,
                              size: 36,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            displayName,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppColors.inkPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              color: device.isEnabled
                                  ? AppColors.green100
                                  : AppColors.background,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: device.isEnabled
                                        ? AppColors.green600
                                        : AppColors.inkMuted,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  device.status,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: device.isEnabled
                                        ? AppColors.green600
                                        : AppColors.inkSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Info rows
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          _InfoRow(
                            icon: Icons.badge_outlined,
                            label: 'ID del dispositivo',
                            value: device.deviceId,
                          ),
                          const Divider(
                              height: 1, color: AppColors.border, indent: 56),
                          _InfoRow(
                            icon: Icons.computer_outlined,
                            label: 'Sistema operativo',
                            value:
                                '${device.operatingSystem} ${device.osVersion}',
                          ),
                          const Divider(
                              height: 1, color: AppColors.border, indent: 56),
                          _InfoRow(
                            icon: Icons.category_outlined,
                            label: 'Tipo',
                            value: device.deviceType,
                          ),
                          if (device.enrollmentDate != null) ...[
                            const Divider(
                                height: 1,
                                color: AppColors.border,
                                indent: 56),
                            _InfoRow(
                              icon: Icons.calendar_today_outlined,
                              label: 'Fecha de registro',
                              value: device.enrollmentDate!,
                            ),
                          ],
                          if (device.label != null &&
                              device.label!.isNotEmpty) ...[
                            const Divider(
                                height: 1,
                                color: AppColors.border,
                                indent: 56),
                            _InfoRow(
                              icon: Icons.label_outline,
                              label: 'Etiqueta',
                              value: device.label!,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            // Action buttons
            if (_loading)
              const LinearProgressIndicator(
                minHeight: 2,
                color: AppColors.primary,
                backgroundColor: AppColors.border,
              ),
            Container(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
              decoration: const BoxDecoration(
                color: AppColors.background,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                children: [
                  if (!device.isEnabled)
                    _ActionButton(
                      label: 'Habilitar acceso',
                      icon: Icons.wifi,
                      color: AppColors.primary,
                      onPressed: _loading ? null : _enableDevice,
                    )
                  else
                    _ActionButton(
                      label: 'Revocar acceso',
                      icon: Icons.wifi_off,
                      color: const Color(0xFFD97706),
                      onPressed: _loading ? null : _revokeDevice,
                    ),
                  const SizedBox(height: 10),
                  _ActionButton(
                    label: 'Editar etiqueta',
                    icon: Icons.edit_outlined,
                    color: AppColors.inkSecondary,
                    onPressed: _loading ? null : _editLabel,
                    outlined: true,
                  ),
                  const SizedBox(height: 10),
                  _ActionButton(
                    label: 'Eliminar dispositivo',
                    icon: Icons.delete_outline,
                    color: AppColors.error,
                    onPressed: _loading ? null : _deleteDevice,
                    outlined: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppColors.inkSecondary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.inkPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;
  final bool outlined;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    this.onPressed,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ],
    );

    if (outlined) {
      return OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          minimumSize: const Size(double.infinity, 52),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: BorderSide(color: color, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: content,
      );
    }

    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 52),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: content,
    );
  }
}
