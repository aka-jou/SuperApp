import 'package:flutter/material.dart';

import '../../core/constants/app_routes.dart';
import '../../core/services/cart_service.dart';
import '../../core/services/catalog_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/list_model.dart';
import '../../models/product_model.dart';
import '../main_shell/main_shell.dart';

/// Pantalla "Mi lista". Vive dentro del shell — sin Scaffold ni back button
/// (a menos que se haya abierto fuera del shell, lo manejamos abajo).
///
/// Lee/edita el carrito vía `CartService` para mantenerse sincronizada con
/// la pantalla de búsqueda.
class ShoppingListScreen extends StatelessWidget {
  const ShoppingListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.pearl,
      child: SafeArea(
        bottom: false,
        child: ValueListenableBuilder<ShoppingListModel>(
          valueListenable: CartService.instance.list,
          builder: (_, cart, __) {
            return Column(
              children: [
                _Header(canPop: Navigator.canPop(context)),
                Expanded(
                  child: cart.items.isEmpty
                      ? _EmptyState(
                    onAddItems: () => MainShell.of(context)
                        ?.switchTab(MainShellTab.search),
                  )
                      : ListView.separated(
                    padding:
                    const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    itemCount: cart.items.length,
                    separatorBuilder: (_, __) =>
                    const SizedBox(height: 12),
                    itemBuilder: (_, i) => _CartItemTile(
                      item: cart.items[i],
                      onIncrement: () => CartService.instance
                          .increment(cart.items[i].product.id),
                      onDecrement: () => CartService.instance
                          .decrement(cart.items[i].product.id),
                    ),
                  ),
                ),
                if (cart.items.isNotEmpty)
                  _CheckoutBar(
                    itemCount: cart.totalUnits,
                    subtotal: cart.subtotal,
                    onTap: () => Navigator.pushNamed(
                        context, AppRoutes.comparison),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final bool canPop;
  const _Header({required this.canPop});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Row(
        children: [
          if (canPop)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Material(
                color: AppColors.surface,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: AppShadows.soft,
                    ),
                    child: const Icon(Icons.arrow_back,
                        size: 20, color: AppColors.textPrimary),
                  ),
                ),
              ),
            ),
          const Text('Mi lista', style: AppTextStyles.headline),
          const Spacer(),
          ValueListenableBuilder<ShoppingListModel>(
            valueListenable: CartService.instance.list,
            builder: (_, cart, __) {
              if (cart.items.isEmpty) return const SizedBox.shrink();
              return TextButton(
                onPressed: () => _confirmClear(context),
                child: const Text('Vaciar'),
              );
            },
          ),
        ],
      ),
    );
  }

  void _confirmClear(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: const Text('¿Vaciar la lista?'),
        content: const Text('Se eliminarán todos los productos.',
            style: AppTextStyles.bodyMuted),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              CartService.instance.clear();
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              minimumSize: const Size(120, 44),
            ),
            child: const Text('Vaciar'),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onAddItems;
  const _EmptyState({required this.onAddItems});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.shopping_cart_outlined,
                size: 56, color: AppColors.textTertiary),
            const SizedBox(height: 16),
            const Text('Tu lista está vacía',
                style: AppTextStyles.title),
            const SizedBox(height: 6),
            const Text(
              'Busca productos y agrégalos para empezar a comparar precios.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMuted,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onAddItems,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Agregar productos'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(220, 52),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartItemTile extends StatelessWidget {
  final ShoppingListItem item;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  const _CartItemTile({
    required this.item,
    required this.onIncrement,
    required this.onDecrement,
  });

  @override
  Widget build(BuildContext context) {
    final ProductModel product = item.product;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.accentBlueSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(product.icon,
                color: AppColors.charcoal, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.title.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                      () {
                    final p = CatalogRepository.instance
                        .minPriceFor(product.id);
                    if (p == null) return 'Sin precio';
                    return 'desde ${CurrencyFormatter.mxn(p)}';
                  }(),
                  style: AppTextStyles.title.copyWith(fontSize: 15),
                ),
              ],
            ),
          ),
          _QuantityStepper(
            quantity: item.quantity,
            onIncrement: onIncrement,
            onDecrement: onDecrement,
          ),
        ],
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  final int quantity;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  const _QuantityStepper({
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RoundIconButton(
          icon: quantity > 1 ? Icons.remove : Icons.delete_outline,
          color: quantity > 1 ? AppColors.charcoal : AppColors.danger,
          onTap: onDecrement,
        ),
        SizedBox(
          width: 32,
          child: Text(
            '$quantity',
            textAlign: TextAlign.center,
            style: AppTextStyles.title.copyWith(fontSize: 16),
          ),
        ),
        _RoundIconButton(
          icon: Icons.add,
          color: AppColors.charcoal,
          onTap: onIncrement,
        ),
      ],
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _RoundIconButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.softGray,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}

class _CheckoutBar extends StatelessWidget {
  final int itemCount;
  final double subtotal;
  final VoidCallback onTap;

  const _CheckoutBar({
    required this.itemCount,
    required this.subtotal,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        boxShadow: AppShadows.soft,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Subtotal mínimo',
                    style: AppTextStyles.bodyMuted),
                Text(
                  CurrencyFormatter.mxn(subtotal),
                  style: AppTextStyles.title.copyWith(fontSize: 18),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: onTap,
              child: Text('Cotizar Lista ($itemCount items)'),
            ),
          ],
        ),
      ),
    );
  }
}