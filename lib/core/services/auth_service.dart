import 'package:shared_preferences/shared_preferences.dart';

/// Servicio que persiste el estado de autenticación y onboarding en disco.
///
/// Usa `SharedPreferences` para que sobreviva a cierres de app.
/// Singleton con inicialización perezosa: la primera llamada carga las prefs,
/// las siguientes son sincrónas.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const String _kOnboardingDone = 'onboarding_done';
  static const String _kIsAuthenticated = 'is_authenticated';
  static const String _kUserName = 'user_name';
  static const String _kUserEmail = 'user_email';

  SharedPreferences? _prefs;

  /// Llama esto una sola vez al arranque (en main()).
  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  /// ¿El usuario ya pasó por el onboarding alguna vez?
  bool get hasSeenOnboarding =>
      _prefs?.getBool(_kOnboardingDone) ?? false;

  /// ¿El usuario está registrado/autenticado?
  bool get isAuthenticated =>
      _prefs?.getBool(_kIsAuthenticated) ?? false;

  String? get userName => _prefs?.getString(_kUserName);
  String? get userEmail => _prefs?.getString(_kUserEmail);

  /// Marca el onboarding como visto. Ya no se mostrará en futuros arranques.
  Future<void> markOnboardingDone() async {
    await _prefs?.setBool(_kOnboardingDone, true);
  }

  /// Registra/autentica al usuario.
  Future<void> signIn({
    required String name,
    required String email,
  }) async {
    await _prefs?.setBool(_kIsAuthenticated, true);
    await _prefs?.setString(_kUserName, name);
    await _prefs?.setString(_kUserEmail, email);
  }

  /// Cierra sesión. Mantiene `hasSeenOnboarding` para que NO vuelva a mostrar
  /// las páginas de bienvenida — esa parte es "una sola vez en la vida".
  Future<void> signOut() async {
    await _prefs?.setBool(_kIsAuthenticated, false);
    await _prefs?.remove(_kUserName);
    await _prefs?.remove(_kUserEmail);
  }

  /// Útil para pruebas: borra TODO y vuelves a empezar como usuario nuevo.
  Future<void> resetAll() async {
    await _prefs?.clear();
  }
}