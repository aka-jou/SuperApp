import 'package:flutter/material.dart';

import '../../core/constants/app_routes.dart';
import '../../core/services/auth_service.dart';
import '../../core/theme/app_theme.dart';

/// Pantalla de bienvenida con 3 páginas estáticas.
/// Solo aparece la PRIMERA vez que el usuario abre la app.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _currentPage = 0;

  static const _pages = <_OnboardingPageData>[
    _OnboardingPageData(
      eyebrow: 'BIENVENIDO A SUPERAPP',
      icon: Icons.shopping_bag_outlined,
      title: 'Compara y ahorra en el súper',
      subtitle:
      'La forma más inteligente de hacer tu mandado y cuidar tu bolsillo.',
    ),
    _OnboardingPageData(
      icon: Icons.local_offer_outlined,
      title: 'Encuentra los mejores precios',
      subtitle:
      'Comparamos miles de productos de Walmart, Soriana y más en segundos.',
    ),
    _OnboardingPageData(
      icon: Icons.location_on_outlined,
      title: 'Optimiza tu ruta de compras',
      subtitle:
      'Te mostramos los súpers más cercanos según tu ubicación.',
    ),
  ];

  bool get _isLastPage => _currentPage == _pages.length - 1;

  Future<void> _next() async {
    if (_isLastPage) {
      // Marcamos onboarding como visto: NUNCA volverá a aparecer.
      await AuthService.instance.markOnboardingDone();
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, AppRoutes.auth);
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (i) => setState(() => _currentPage = i),
                itemCount: _pages.length,
                itemBuilder: (_, i) => _OnboardingPage(data: _pages[i]),
              ),
            ),
            _PageIndicator(count: _pages.length, current: _currentPage),
            const SizedBox(height: 32),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: ElevatedButton(
                onPressed: _next,
                child: Text(_isLastPage ? 'Comenzar' : 'Siguiente'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPageData {
  final String? eyebrow;
  final IconData icon;
  final String title;
  final String subtitle;
  const _OnboardingPageData({
    this.eyebrow,
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}

class _OnboardingPage extends StatelessWidget {
  final _OnboardingPageData data;
  const _OnboardingPage({required this.data});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              color: AppColors.accentBlueSoft,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Icon(data.icon, size: 56, color: AppColors.charcoal),
          ),
          const SizedBox(height: 32),
          if (data.eyebrow != null) ...[
            Text(data.eyebrow!, style: AppTextStyles.eyebrow),
            const SizedBox(height: 12),
          ],
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: AppTextStyles.displayLarge,
          ),
          const SizedBox(height: 16),
          Text(
            data.subtitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMuted,
          ),
        ],
      ),
    );
  }
}

class _PageIndicator extends StatelessWidget {
  final int count;
  final int current;
  const _PageIndicator({required this.count, required this.current});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final active = i == current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: active ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: active ? AppColors.charcoal : AppColors.divider,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}