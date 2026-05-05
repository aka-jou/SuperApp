import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/constants/app_routes.dart';
import 'core/constants/supabase_config.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_screen.dart';
import 'features/comparison/comparison_screen.dart';
import 'features/list_detail/list_detail_screen.dart';
import 'features/main_shell/main_shell.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/route_map/route_map_screen.dart';
import 'features/splash/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa Supabase ANTES de runApp.
  // Si las credenciales son inválidas, fallará con un error claro
  // en consola pero la app no crasheará — el Splash mostrará error.
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  runApp(const SuperApp());
}

class SuperApp extends StatelessWidget {
  const SuperApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SuperApp',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.splash,
      routes: {
        AppRoutes.splash: (_) => const SplashScreen(),
        AppRoutes.onboarding: (_) => const OnboardingScreen(),
        AppRoutes.auth: (_) => const LoginScreen(),
        AppRoutes.home: (_) => const MainShell(),
        AppRoutes.comparison: (_) => const ComparisonScreen(),
        AppRoutes.routeMap: (_) => const RouteMapScreen(),
        AppRoutes.listDetail: (_) => const ListDetailScreen(),
      },
    );
  }
}