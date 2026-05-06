import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../widgets/primary_button.dart';
import '../widgets/secondary_button.dart';
import '../widgets/step_item.dart';

class InstallProfileScreen extends StatefulWidget {
  final String profileUrl;
  final bool autoStart;

  const InstallProfileScreen({
    super.key,
    required this.profileUrl,
    this.autoStart = false,
  });

  @override
  State<InstallProfileScreen> createState() => _InstallProfileScreenState();
}

class _InstallProfileScreenState extends State<InstallProfileScreen>
    with WidgetsBindingObserver {
  bool _downloading = false;
  bool _installed = false;
  bool _profileLoaded = false;
  AppLifecycleState? _lastLifecycle;
  _SafariBrowser? _browser;

  static const _channel = MethodChannel('com.xecuoia.passpoint/open_file');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.autoStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _downloadProfile());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Cuando el popup de iOS (Allow/Cancel) se descarta, el app transita de
    // paused → inactive mientras SFSafariViewController sigue abierto.
    // Usamos esa transición como señal para cerrar el browser automáticamente.
    if (_browser != null &&
        _profileLoaded &&
        _lastLifecycle == AppLifecycleState.paused &&
        state == AppLifecycleState.inactive) {
      _browser?.close();
    }
    _lastLifecycle = state;
  }

  Future<void> _downloadProfile() async {
    if (_downloading || _installed) return;
    setState(() => _downloading = true);
    try {
      if (Platform.isAndroid) {
        final res = await ApiService.downloadFile(widget.profileUrl);
        if (res.statusCode < 200 || res.statusCode >= 300) {
          throw Exception('Error al descargar el perfil (${res.statusCode})');
        }
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/wifi_profile.conf');
        await file.writeAsBytes(res.bodyBytes);
        if (mounted) setState(() => _installed = true);
        try {
          await _channel.invokeMethod('openFile', {'path': file.path});
        } catch (_) {
          await launchUrl(Uri.parse(widget.profileUrl),
              mode: LaunchMode.inAppBrowserView);
        }
        await Future.delayed(const Duration(milliseconds: 600));
        if (mounted) Navigator.pop(context, true);
      } else if (Platform.isIOS) {
        if (mounted) setState(() => _installed = true);
        _browser = _SafariBrowser(
          onPageLoaded: () {
            if (mounted) setState(() => _profileLoaded = true);
          },
          onClose: () {
            _browser = null;
            if (mounted) Navigator.pop(context, true);
          },
        );
        await _browser!.open(url: WebUri(widget.profileUrl));
      } else {
        await launchUrl(
          Uri.parse(widget.profileUrl),
          mode: LaunchMode.externalApplication,
        );
      }
    } catch (e) {
      if (mounted) setState(() => _installed = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al descargar: ${ApiService.errorMessage(e)}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  List<Widget> _buildSteps() {
    if (Platform.isIOS) {
      return const [
        StepItem(
          number: 1,
          title: 'Descargar el perfil',
          description:
              'Se abrirá un navegador integrado para descargar el archivo de configuración.',
        ),
        StepItem(
          number: 2,
          title: 'Autorizar la descarga',
          description:
              'iOS te pedirá permiso para descargar el perfil. Acéptalo o cancélalo — la app se cerrará automáticamente.',
        ),
        StepItem(
          number: 3,
          title: 'Instalar en Ajustes',
          description:
              'Ve a Ajustes → General → VPN y gestión de dispositivos → Perfil descargado e introduce tu PIN.',
          isLast: true,
        ),
      ];
    } else if (Platform.isMacOS) {
      return const [
        StepItem(
          number: 1,
          title: 'Descargar el perfil',
          description: 'Se descargará el archivo de configuración .mobileconfig.',
        ),
        StepItem(
          number: 2,
          title: 'Abrir el perfil',
          description: 'Haz doble clic en el archivo descargado.',
        ),
        StepItem(
          number: 3,
          title: 'Instalar',
          description:
              'En Preferencias del Sistema → Perfiles, haz clic en Instalar.',
          isLast: true,
        ),
      ];
    } else if (Platform.isAndroid) {
      return const [
        StepItem(
          number: 1,
          title: 'Descargar el perfil',
          description:
              'Se descargará el archivo de configuración en tu dispositivo.',
        ),
        StepItem(
          number: 2,
          title: 'Abrir el archivo',
          description:
              'La aplicación abrirá el archivo automáticamente y volverás a la pantalla de dispositivos.',
        ),
        StepItem(
          number: 3,
          title: 'Confirmar instalación',
          description:
              'Ve a Ajustes → Seguridad → Instalar desde almacenamiento y sigue las instrucciones.',
          isLast: true,
        ),
      ];
    } else {
      return const [
        StepItem(
          number: 1,
          title: 'Descargar el perfil',
          description:
              'Se abrirá el navegador para descargar el archivo de configuración.',
        ),
        StepItem(
          number: 2,
          title: 'Instalar el perfil',
          description:
              'Sigue las instrucciones del sistema operativo para instalar el perfil WiFi.',
        ),
        StepItem(
          number: 3,
          title: 'Conectar',
          description: 'La red Passpoint® aparecerá disponible automáticamente.',
          isLast: true,
        ),
      ];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: GestureDetector(
                onTap: () => Navigator.pop(context, true),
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
            ),
            const SizedBox(height: 24),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'Instalar perfil WiFi',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkPrimary,
                  height: 1.2,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'Hotspot 2.0 · Passpoint® — tres pasos sencillos',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.inkSecondary,
                ),
              ),
            ),
            const SizedBox(height: 32),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(children: _buildSteps()),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
              decoration: const BoxDecoration(
                color: AppColors.background,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                children: [
                  PrimaryButton(
                    label: 'Descargar perfil',
                    onPressed: (_downloading || _installed) ? null : _downloadProfile,
                    isLoading: _downloading,
                    icon: const Icon(Icons.download_outlined,
                        size: 20, color: Colors.white),
                  ),
                  const SizedBox(height: 10),
                  SecondaryButton(
                    label: 'Mis dispositivos',
                    onPressed: () => Navigator.pop(context, true),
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

class _SafariBrowser extends ChromeSafariBrowser {
  final VoidCallback onClose;
  final VoidCallback? onPageLoaded;

  _SafariBrowser({required this.onClose, this.onPageLoaded});

  @override
  void onClosed() => onClose();

  @override
  void onCompletedInitialLoad(bool? didLoadSuccessfully) {
    // Señal de que la página cargó y el popup de iOS ya debería haberse mostrado.
    onPageLoaded?.call();
  }
}
