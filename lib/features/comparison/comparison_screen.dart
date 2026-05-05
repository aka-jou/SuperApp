import 'package:flutter/material.dart';

import '../../core/constants/app_routes.dart';
import '../../core/services/cart_service.dart';
import '../../core/services/lists_service.dart';
import '../../core/services/quote_engine.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/list_model.dart';

/// Cotización inteligente.
///
/// Lee el carrito en vivo (`CartService.instance.list`), pasa la lista al
/// `QuoteEngine` y muestra los resultados. Cada vez que el carrito cambia,
/// la pantalla se recotiza automáticamente.
///
/// Permite guardar la lista actual con un nombre para revisar el historial
/// después y volver a cotizarla cuando quieras.
class ComparisonScreen extends StatelessWidget {
  const ComparisonScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tu Cotización Inteligente'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          ValueListenableBuilder<ShoppingListModel>(
            valueListenable: CartService.instance.list,
            builder: (_, cart, __) {
              if (cart.items.isEmpty) return const SizedBox.shrink();
              return IconButton(
                icon: const Icon(Icons.bookmark_add_outlined),
                tooltip: 'Guardar lista',
                onPressed: () => _showSaveDialog(context, cart),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: ValueListenableBuilder<ShoppingListModel>(
          valueListenable: CartService.instance.list,
          builder: (_, cart, __) {
            final result = QuoteEngine.quote(list: cart);

            if (result.isEmpty) {
              return _EmptyState(
                onGoBack: () => Navigator.pop(context),
              );
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                _SavingsHero(
                  amount: result.maxSavings,
                  itemCount: cart.totalUnits,
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Súpers cerca de ti',
                        style: AppTextStyles.title),
                    Text('${result.quotes.length} resultados',
                        style: AppTextStyles.caption),
                  ],
                ),
                const SizedBox(height: 14),
                ...result.quotes.map(
                      (q) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _StoreCard(quote: q),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _showSaveDialog(BuildContext context, ShoppingListModel cart) {
    final controller = TextEditingController(
      text: 'Lista del ${_today()}',
    );
    final result = QuoteEngine.quote(list: cart);
    final winner = result.quotes.isNotEmpty ? result.quotes.first : null;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Guardar lista'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Dale un nombre para encontrarla fácilmente.',
              style: AppTextStyles.bodyMuted,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Ej. Súper Semanal',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isEmpty) return;

              // Creamos la lista con un id nuevo y le agregamos
              // un primer registro de cotización con la opción ganadora.
              var list = ShoppingListModel(
                id: ListsService.generateId(),
                name: name,
                items: cart.items
                    .map((it) => ShoppingListItem(
                  product: it.product,
                  quantity: it.quantity,
                ))
                    .toList(),
              );

              if (winner != null) {
                list = list.withPurchase(PurchaseRecord(
                  date: DateTime.now(),
                  storeId: winner.store.id,
                  storeName: winner.store.name,
                  amountPaid: winner.totalPrice,
                  savings: result.maxSavings,
                ));
              }

              await ListsService.instance.upsert(list);
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  behavior: SnackBarBehavior.floating,
                  content: Text('Lista "$name" guardada'),
                ),
              );
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  String _today() {
    final d = DateTime.now();
    return '${d.day}/${d.month}/${d.year}';
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onGoBack;
  const _EmptyState({required this.onGoBack});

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
            const Text('No hay nada que cotizar', style: AppTextStyles.title),
            const SizedBox(height: 6),
            const Text(
              'Agrega productos a tu lista y vuelve a cotizar.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMuted,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: onGoBack,
              child: const Text('Volver a la lista'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SavingsHero extends StatelessWidget {
  final double amount;
  final int itemCount;
  const _SavingsHero({required this.amount, required this.itemCount});

  @override
  Widget build(BuildContext context) {
    final hasSavings = amount > 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1F2937), Color(0xFF0F1F19)],
        ),
        boxShadow: AppShadows.medium,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.auto_awesome,
                  color: AppColors.success, size: 16),
              const SizedBox(width: 8),
              Text(
                hasSavings ? 'AHORRO MÁXIMO' : 'TU MEJOR OPCIÓN',
                style: AppTextStyles.eyebrow.copyWith(
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (hasSavings)
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
                children: [
                  TextSpan(text: CurrencyFormatter.mxn(amount)),
                  const TextSpan(
                    text: '  MXN',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
            )
          else
            const Text(
              'Encontramos los mejores precios para ti',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          const SizedBox(height: 8),
          Text(
            hasSavings
                ? 'Comparado con la opción más cara'
                : 'Cotizando $itemCount productos',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              color: Color(0xFFB7BCC6),
            ),
          ),
        ],
      ),
    );
  }
}

class _StoreCard extends StatelessWidget {
  final StoreQuote quote;
  const _StoreCard({required this.quote});

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: quote.isWinner
            ? Border.all(color: AppColors.gold, width: 1.6)
            : null,
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _StoreLogo(
                  text: quote.store.logoText, color: quote.store.logoColor),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(quote.store.name,
                        style: AppTextStyles.title.copyWith(fontSize: 17)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 14, color: AppColors.textTertiary),
                        const SizedBox(width: 4),
                        Text(
                          '${quote.store.distanceKm} km',
                          style: AppTextStyles.caption.copyWith(fontSize: 13),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Text(
                CurrencyFormatter.mxn(quote.totalPrice),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _AvailabilityBanner(quote: quote),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () => Navigator.pushNamed(
                context,
                AppRoutes.routeMap,
                arguments: quote.store,
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: quote.isWinner
                    ? AppColors.charcoal
                    : AppColors.softGray,
                foregroundColor: quote.isWinner
                    ? Colors.white
                    : AppColors.textPrimary,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('Ver Mapa / Ir'),
            ),
          ),
        ],
      ),
    );

    if (!quote.isWinner) return card;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(padding: const EdgeInsets.only(top: 14), child: card),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.goldSoft,
                border: Border.all(color: AppColors.gold, width: 1.4),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.workspace_premium,
                      size: 14, color: AppColors.gold),
                  const SizedBox(width: 6),
                  Text(
                    'RECOMENDADO',
                    style: AppTextStyles.eyebrow.copyWith(
                      color: AppColors.gold,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StoreLogo extends StatelessWidget {
  final String text;
  final Color color;
  const _StoreLogo({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'Inter',
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
    );
  }
}

class _AvailabilityBanner extends StatelessWidget {
  final StoreQuote quote;
  const _AvailabilityBanner({required this.quote});

  @override
  Widget build(BuildContext context) {
    final color = quote.isComplete ? AppColors.success : AppColors.warning;
    final bg = quote.isComplete
        ? AppColors.successSoft
        : AppColors.warningSoft;
    final icon =
    quote.isComplete ? Icons.check_circle_outline : Icons.error_outline;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Disponibilidad: ${quote.availableProducts}/${quote.totalProducts} productos',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
                if (quote.missingLabel != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    quote.missingLabel!,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ] else if (quote.isComplete) ...[
                  const SizedBox(height: 2),
                  const Text(
                    '(Completo)',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}