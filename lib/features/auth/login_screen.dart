import 'package:flutter/material.dart';

import '../../core/constants/app_routes.dart';
import '../../core/services/auth_service.dart';
import '../../core/theme/app_theme.dart';

/// Pantalla de autenticación. Sin opción de invitado: el usuario DEBE
/// registrarse para poder usar la app.
///
/// - Google/Apple: simulan OAuth (un tap basta como en cualquier app real).
/// - Email: abre un bottom sheet con campos nombre/email/password.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(flex: 2),
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: AppColors.charcoal,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(
                  Icons.shopping_bag_outlined,
                  color: Colors.white,
                  size: 42,
                ),
              ),
              const SizedBox(height: 24),
              const Text('Únete a SuperApp', style: AppTextStyles.displayLarge),
              const SizedBox(height: 12),
              const Text(
                'Crea tu cuenta para guardar tus listas',
                style: AppTextStyles.bodyMuted,
                textAlign: TextAlign.center,
              ),
              const Spacer(flex: 3),
              _SocialButton(
                label: 'Continuar con Google',
                leading: const _GoogleGlyph(),
                onPressed: () => _socialSignIn(
                  context,
                  name: 'Usuario Google',
                  email: 'usuario@gmail.com',
                ),
                background: Colors.white,
                foreground: AppColors.textPrimary,
                border: AppColors.divider,
              ),
              const SizedBox(height: 12),
              _SocialButton(
                label: 'Continuar con Apple',
                leading: const Icon(Icons.apple, size: 22, color: Colors.white),
                onPressed: () => _socialSignIn(
                  context,
                  name: 'Usuario Apple',
                  email: 'usuario@icloud.com',
                ),
                background: AppColors.charcoal,
                foreground: Colors.white,
              ),
              const SizedBox(height: 12),
              _SocialButton(
                label: 'Registrarse con Email',
                leading: const Icon(Icons.mail_outline,
                    size: 20, color: Colors.white),
                onPressed: () => _showEmailRegister(context),
                background: AppColors.charcoal,
                foreground: Colors.white,
              ),
              const SizedBox(height: 24),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Al continuar aceptas los Términos y la Política de Privacidad.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption,
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _socialSignIn(
      BuildContext context, {
        required String name,
        required String email,
      }) async {
    await AuthService.instance.signIn(name: name, email: email);
    if (!context.mounted) return;
    Navigator.pushReplacementNamed(context, AppRoutes.home);
  }

  void _showEmailRegister(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _EmailRegisterSheet(),
    );
  }
}

/// Bottom sheet de registro con email.
class _EmailRegisterSheet extends StatefulWidget {
  const _EmailRegisterSheet();

  @override
  State<_EmailRegisterSheet> createState() => _EmailRegisterSheetState();
}

class _EmailRegisterSheetState extends State<_EmailRegisterSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _passwordVisible = false;
  bool _submitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);

    // Simulamos llamada a backend (en producción aquí va la API real).
    await Future.delayed(const Duration(milliseconds: 600));

    await AuthService.instance.signIn(
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
    );

    if (!mounted) return;
    Navigator.pop(context); // cierra bottom sheet
    Navigator.pushReplacementNamed(context, AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + viewInsets.bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Text('Crear cuenta', style: AppTextStyles.headline),
              const SizedBox(height: 6),
              const Text(
                'Solo necesitamos unos datos básicos.',
                style: AppTextStyles.bodyMuted,
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nombre',
                  hintText: 'Tu nombre completo',
                ),
                validator: (v) {
                  if (v == null || v.trim().length < 2) {
                    return 'Ingresa al menos 2 caracteres';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'tucorreo@ejemplo.com',
                ),
                validator: (v) {
                  final value = v?.trim() ?? '';
                  // Validación simple: contiene @ y al menos un punto después.
                  if (!value.contains('@') || !value.contains('.')) {
                    return 'Email no válido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passCtrl,
                obscureText: !_passwordVisible,
                decoration: InputDecoration(
                  labelText: 'Contraseña',
                  hintText: 'Mínimo 6 caracteres',
                  suffixIcon: IconButton(
                    icon: Icon(
                      _passwordVisible
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: AppColors.textTertiary,
                    ),
                    onPressed: () => setState(
                            () => _passwordVisible = !_passwordVisible),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.length < 6) {
                    return 'Mínimo 6 caracteres';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.5,
                  ),
                )
                    : const Text('Crear cuenta'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  final String label;
  final Widget leading;
  final VoidCallback onPressed;
  final Color background;
  final Color foreground;
  final Color? border;

  const _SocialButton({
    required this.label,
    required this.leading,
    required this.onPressed,
    required this.background,
    required this.foreground,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(16),
        elevation: 0,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: border != null
                  ? Border.all(color: border!, width: 1.2)
                  : null,
              boxShadow: background == AppColors.charcoal
                  ? AppShadows.soft
                  : null,
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                leading,
                const SizedBox(width: 12),
                Text(
                  label,
                  style: AppTextStyles.button.copyWith(color: foreground),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GoogleGlyph extends StatelessWidget {
  const _GoogleGlyph();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 22,
      height: 22,
      child: Center(
        child: Text(
          'G',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Color(0xFF4285F4),
          ),
        ),
      ),
    );
  }
}