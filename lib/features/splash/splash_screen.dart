import 'package:flutter/material.dart';

import '../../core/constants/app_routes.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/catalog_repository.dart';
import '../../core/services/lists_service.dart';
import '../../core/theme/app_theme.dart';

/// Pantalla de arranque.
///
/// Responsabilidades:
/// 1. Cargar AuthService (estado de login persistido)
/// 2. Cargar ListsService (listas guardadas del usuario)
/// 3. Cargar CatalogRepository (productos, sucursales, precios desde Supabase)
/// 4. Decidir ruta inicial:
///    - Sin onboarding visto → onboarding
///    - Sin login → auth
///    - Login OK → home (MainShell)
///
/// Si la carga del catálogo falla, muestra pantalla de error con retry —
/// sin catálogo la app no funciona.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String _statusMessage = 'Iniciando…';
  bool _hasError = false;
  String? _errorDetail;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    setState(() {
      _hasError = false;
      _errorDetail = null;
      _statusMessage = 'Cargando preferencias…';
    });

    try {
      // 1) Servicios locales (rápidos)
      await Future.wait([
        AuthService.instance.init(),
        ListsService.instance.init(),
      ]);

      // 2) Catálogo desde Supabase (puede tardar 1-3 seg en red lenta)
      setState(() => _statusMessage = 'Cargando catálogo…');
      await CatalogRepository.instance.loadAll();

      // 3) Pequeño delay para que el splash se vea fluido
      await Future.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;

      _navigateNext();
    } catch (e, st) {
      debugPrint('Bootstrap error: $e\n$st');
      if (!mounted) return;
      setState(() {
        _hasError = true;
        _errorDetail = e.toString();
      });
    }
  }

  void _navigateNext() {
    final auth = AuthService.instance;
    String nextRoute;

    if (!auth.hasSeenOnboarding) {
      nextRoute = AppRoutes.onboarding;
    } else if (!auth.isAuthenticated) {
      nextRoute = AppRoutes.auth;
    } else {
      nextRoute = AppRoutes.home;
    }

    Navigator.pushReplacementNamed(context, nextRoute);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: _hasError ? _buildError() : _buildLoading(),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            color: AppColors.charcoal,
            borderRadius: BorderRadius.circular(22),
          ),
          child: const Icon(Icons.shopping_bag_outlined,
              color: Colors.white, size: 42),
        ),
        const SizedBox(height: 20),
        const Text('SuperApp', style: AppTextStyles.headline),
        const SizedBox(height: 32),
        const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            color: AppColors.charcoal,
            strokeWidth: 2.5,
          ),
        ),
        const SizedBox(height: 16),
        Text(_statusMessage, style: AppTextStyles.bodyMuted),
      ],
    );
  }

  Widget _buildError() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.cloud_off,
            size: 56, color: AppColors.textTertiary),
        const SizedBox(height: 16),
        const Text('No se pudo conectar', style: AppTextStyles.headline),
        const SizedBox(height: 8),
        const Text(
          'Verifica tu conexión a internet e intenta de nuevo.',
          style: AppTextStyles.bodyMuted,
          textAlign: TextAlign.center,
        ),
        if (_errorDetail != null) ...[
          const SizedBox(height: 12),
          Text(
            _errorDetail!,
            style: AppTextStyles.caption,
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 24),
        ElevatedButton.icon(
          onPressed: _bootstrap,
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Reintentar'),
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(180, 48),
          ),
        ),
      ],
    );
  }
}