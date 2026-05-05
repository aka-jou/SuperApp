/// Rutas nombradas de la app, centralizadas para evitar strings sueltos.
///
/// Flujo:
/// - `splash` es la ruta inicial. Decide a dónde mandar al usuario según
///   si vio el onboarding y si está autenticado.
/// - `home` apunta al `MainShell`, con 4 tabs internas (Inicio, Buscar,
///   Lista, Perfil) — los tabs NO tienen rutas individuales.
class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String auth = '/auth';

  /// Shell con bottom navigation (Inicio / Buscar / Lista / Perfil).
  static const String home = '/home';

  /// Pantallas que se abren ENCIMA del shell con push.
  static const String comparison = '/comparison';
  static const String routeMap = '/route-map';
  static const String listDetail = '/list-detail';
}