import 'package:flutter/material.dart';

import '../../core/constants/app_routes.dart';
import '../../core/services/auth_service.dart';
import '../../core/theme/app_theme.dart';

/// Perfil del usuario. Vive dentro de `MainShell` (sin Scaffold propio).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  double _searchRadiusKm = 5;
  bool _notificationsEnabled = true;

  @override
  Widget build(BuildContext context) {
    final auth = AuthService.instance;
    return Container(
      color: AppColors.pearl,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            const _Header(),
            const SizedBox(height: 24),
            _UserCard(
              name: auth.userName ?? 'Usuario',
              email: auth.userEmail ?? '',
            ),
            const SizedBox(height: 28),
            Text('PREFERENCIAS DE BÚSQUEDA',
                style: AppTextStyles.eyebrow.copyWith(
                  color: AppColors.textTertiary,
                )),
            const SizedBox(height: 12),
            _SearchRadiusCard(
              valueKm: _searchRadiusKm,
              onChanged: (v) => setState(() => _searchRadiusKm = v),
            ),
            const SizedBox(height: 12),
            _NotificationsCard(
              enabled: _notificationsEnabled,
              onChanged: (v) => setState(() => _notificationsEnabled = v),
            ),
            const SizedBox(height: 24),
            const _OptionTile(
              icon: Icons.lock_outline,
              label: 'Cuenta y privacidad',
            ),
            const SizedBox(height: 12),
            const _OptionTile(
              icon: Icons.credit_card_outlined,
              label: 'Métodos de pago',
            ),
            const SizedBox(height: 12),
            const _OptionTile(
              icon: Icons.help_outline,
              label: 'Ayuda y soporte',
            ),
            const SizedBox(height: 28),
            _LogoutButton(onPressed: () => _confirmLogout(context)),
          ],
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: const Text('¿Cerrar sesión?'),
        content: const Text(
          'Volverás a la pantalla de inicio de sesión.',
          style: AppTextStyles.bodyMuted,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              // Limpiamos la sesión persistida y volvemos al login.
              // Nota: NO borramos hasSeenOnboarding — el onboarding
              // es de "una sola vez en la vida" del dispositivo.
              await AuthService.instance.signOut();
              if (!context.mounted) return;
              Navigator.pop(ctx);
              Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.auth,
                    (_) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              minimumSize: const Size(120, 44),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [Text('Perfil', style: AppTextStyles.headline)],
    );
  }
}

class _UserCard extends StatelessWidget {
  final String name;
  final String email;
  const _UserCard({required this.name, required this.email});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: const BoxDecoration(
            color: AppColors.accentBlueSoft,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.person_outline,
              size: 30, color: AppColors.charcoal),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: AppTextStyles.title.copyWith(fontSize: 17)),
              const SizedBox(height: 2),
              Text(email,
                  style: AppTextStyles.bodyMuted.copyWith(fontSize: 14)),
            ],
          ),
        ),
      ],
    );
  }
}

class _SearchRadiusCard extends StatelessWidget {
  final double valueKm;
  final ValueChanged<double> onChanged;
  const _SearchRadiusCard({required this.valueKm, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Radio de búsqueda', style: AppTextStyles.title),
              Text(
                '${valueKm.toStringAsFixed(0)} km',
                style: AppTextStyles.title.copyWith(
                  color: AppColors.accentBlue,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              activeTrackColor: AppColors.charcoal,
              inactiveTrackColor: AppColors.divider,
              thumbColor: AppColors.charcoal,
              overlayColor: AppColors.charcoal.withValues(alpha: 0.1),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
            ),
            child: Slider(
              value: valueKm,
              min: 1,
              max: 20,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationsCard extends StatelessWidget {
  final bool enabled;
  final ValueChanged<bool> onChanged;
  const _NotificationsCard({required this.enabled, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Notificaciones', style: AppTextStyles.title),
                SizedBox(height: 2),
                Text('Ofertas y alertas de precio',
                    style: AppTextStyles.bodyMuted),
              ],
            ),
          ),
          Switch.adaptive(
            value: enabled,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: AppColors.charcoal,
          ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  const _OptionTile({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {},
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: AppShadows.soft,
          ),
          child: Row(
            children: [
              Icon(icon, size: 22, color: AppColors.textPrimary),
              const SizedBox(width: 14),
              Expanded(
                child: Text(label,
                    style: AppTextStyles.title.copyWith(fontSize: 15)),
              ),
              const Icon(Icons.chevron_right,
                  color: AppColors.textTertiary, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _LogoutButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.logout, size: 20),
      label: const Text('Cerrar Sesión'),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.danger,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(56),
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}