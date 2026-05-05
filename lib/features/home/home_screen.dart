import 'package:flutter/material.dart';

import '../../core/constants/app_routes.dart';
import '../../core/services/cart_service.dart';
import '../../core/services/lists_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/list_model.dart';
import '../main_shell/main_shell.dart';

/// Dashboard principal. Vive dentro de `MainShell`.
///
/// Muestra:
/// - Saludo personalizado
/// - Resumen de ahorro total acumulado (si hay listas con historial)
/// - Acceso al buscador
/// - CTA "Crear Nueva Lista"
/// - Las listas guardadas reales del usuario
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.pearl,
      child: SafeArea(
        bottom: false,
        child: ValueListenableBuilder<List<ShoppingListModel>>(
          valueListenable: ListsService.instance.lists,
          builder: (_, savedLists, __) {
            final totalSaved =
                ListsService.instance.totalSavedAcrossAllLists;

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                const _HomeHeader(),
                const SizedBox(height: 24),
                const _Greeting(),
                const SizedBox(height: 20),
                if (totalSaved > 0) ...[
                  _SavingsSummary(amount: totalSaved),
                  const SizedBox(height: 16),
                ],
                _SearchHandoff(
                  onTap: () => MainShell.of(context)
                      ?.switchTab(MainShellTab.search),
                ),
                const SizedBox(height: 20),
                _CreateListCard(
                  onTap: () => MainShell.of(context)
                      ?.switchTab(MainShellTab.list),
                ),
                const SizedBox(height: 28),
                _RecentListsSection(savedLists: savedLists),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.charcoal,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.shopping_bag_outlined,
              color: Colors.white, size: 22),
        ),
        const SizedBox(width: 12),
        const Text('SuperApp', style: AppTextStyles.title),
        const Spacer(),
        ValueListenableBuilder<ShoppingListModel>(
          valueListenable: CartService.instance.list,
          builder: (_, cart, __) {
            if (cart.totalUnits == 0) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () =>
                    MainShell.of(context)?.switchTab(MainShellTab.list),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.charcoal,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.shopping_cart,
                          size: 14, color: Colors.white),
                      const SizedBox(width: 6),
                      Text(
                        '${cart.totalUnits}',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        Material(
          color: AppColors.accentBlueSoft,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () =>
                MainShell.of(context)?.switchTab(MainShellTab.profile),
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(shape: BoxShape.circle),
              child: const Icon(Icons.person_outline,
                  color: AppColors.charcoal, size: 22),
            ),
          ),
        ),
      ],
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Text('Hola Jou', style: AppTextStyles.bodyMuted),
        SizedBox(height: 4),
        Text('¿Qué vas a comprar hoy?', style: AppTextStyles.displayLarge),
      ],
    );
  }
}

/// Card que muestra el ahorro total acumulado en todas las listas.
class _SavingsSummary extends StatelessWidget {
  final double amount;
  const _SavingsSummary({required this.amount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.successSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.success.withValues(alpha: 0.3),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.success,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.savings_outlined,
                color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Has ahorrado en total',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w700,
                    )),
                const SizedBox(height: 2),
                Text(
                  CurrencyFormatter.mxnWithSuffix(amount),
                  style: AppTextStyles.title.copyWith(fontSize: 20),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchHandoff extends StatelessWidget {
  final VoidCallback onTap;
  const _SearchHandoff({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.softGray,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(
            children: [
              const Icon(Icons.search,
                  color: AppColors.textTertiary, size: 22),
              const SizedBox(width: 12),
              Text(
                'Buscar productos...',
                style: AppTextStyles.bodyMuted.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreateListCard extends StatelessWidget {
  final VoidCallback onTap;
  const _CreateListCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.charcoal,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppShadows.medium,
          ),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Crear Nueva Lista',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.add, color: Colors.white, size: 22),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentListsSection extends StatelessWidget {
  final List<ShoppingListModel> savedLists;
  const _RecentListsSection({required this.savedLists});

  @override
  Widget build(BuildContext context) {
    if (savedLists.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppShadows.soft,
        ),
        child: const Column(
          children: [
            Icon(Icons.list_alt_outlined,
                size: 40, color: AppColors.textTertiary),
            SizedBox(height: 12),
            Text('Aún no tienes listas guardadas',
                style: AppTextStyles.title),
            SizedBox(height: 4),
            Text(
              'Cuando cotices una lista, podrás guardarla aquí para reutilizarla.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMuted,
            ),
          ],
        ),
      );
    }

    // Mostramos las más recientes primero (por fecha de uso o creación).
    final sorted = List<ShoppingListModel>.from(savedLists);
    sorted.sort((a, b) {
      final aDate = a.lastUsed ?? a.createdAt;
      final bDate = b.lastUsed ?? b.createdAt;
      return bDate.compareTo(aDate);
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Mis listas guardadas', style: AppTextStyles.title),
            if (sorted.length > 3)
              Text(
                '${sorted.length} listas',
                style: AppTextStyles.caption,
              ),
          ],
        ),
        const SizedBox(height: 14),
        ...sorted.take(5).map(
              (list) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _SavedListCard(list: list),
          ),
        ),
      ],
    );
  }
}

class _SavedListCard extends StatelessWidget {
  final ShoppingListModel list;
  const _SavedListCard({required this.list});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.listDetail,
          arguments: list.id,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: AppShadows.soft,
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.accentBlueSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.list_alt_rounded,
                    color: AppColors.charcoal, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(list.name,
                        style: AppTextStyles.title.copyWith(fontSize: 16),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(
                      _subtitle(list),
                      style: AppTextStyles.caption.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              if (list.totalSaved > 0) ...[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Ahorrado',
                        style: AppTextStyles.caption),
                    Text(
                      CurrencyFormatter.mxn(list.totalSaved),
                      style: AppTextStyles.title.copyWith(
                        fontSize: 14,
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
              ],
              const Icon(Icons.chevron_right,
                  color: AppColors.textTertiary, size: 22),
            ],
          ),
        ),
      ),
    );
  }

  String _subtitle(ShoppingListModel list) {
    final productsLabel = '${list.productCount} productos';
    if (list.timesUsed == 0) return productsLabel;
    return '$productsLabel · usada ${list.timesUsed} ${list.timesUsed == 1 ? "vez" : "veces"}';
  }
}