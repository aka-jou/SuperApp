import 'package:flutter/material.dart';

import '../../core/services/cart_service.dart';
import '../../core/services/catalog_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/list_model.dart';
import '../../models/product_model.dart';
import '../../models/store_model.dart';
import '../main_shell/main_shell.dart';

/// Buscador de productos con sugerencias por supermercado.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<ProductModel> get _results {
    final all = CatalogRepository.instance.searchProducts(_query);
    // Limitamos para no renderizar 1500 items de golpe.
    return all.take(50).toList();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: Row(
              children: [
                Text('Buscador', style: AppTextStyles.headline),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: TextField(
              controller: _controller,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Busca leche, pan, huevo…',
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(left: 16, right: 12),
                  child: Icon(Icons.search,
                      color: AppColors.textTertiary, size: 22),
                ),
                prefixIconConstraints:
                const BoxConstraints(minWidth: 0, minHeight: 0),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.close,
                      color: AppColors.textTertiary, size: 20),
                  onPressed: () {
                    _controller.clear();
                    setState(() => _query = '');
                  },
                )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: _results.isEmpty
                ? _buildEmptyState()
                : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              itemCount: _results.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) =>
                  _ProductSuggestionTile(product: _results[i]),
            ),
          ),
          ValueListenableBuilder<ShoppingListModel>(
            valueListenable: CartService.instance.list,
            builder: (_, cart, __) {
              if (cart.totalUnits == 0) return const SizedBox.shrink();
              return _ViewListBar(itemCount: cart.totalUnits);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off,
                size: 56, color: AppColors.textTertiary),
            const SizedBox(height: 16),
            Text(
              _query.isEmpty
                  ? 'Escribe para buscar'
                  : 'Sin resultados',
              style: AppTextStyles.title,
            ),
            if (_query.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'No encontramos productos para "$_query".',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMuted,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProductSuggestionTile extends StatelessWidget {
  final ProductModel product;
  const _ProductSuggestionTile({required this.product});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ShoppingListModel>(
      valueListenable: CartService.instance.list,
      builder: (_, cart, __) {
        final inCart = cart.items.any((it) => it.product.id == product.id);
        final repo = CatalogRepository.instance;
        final minPrice = repo.minPriceFor(product.id);
        final storeIds = repo.availableStoreIds(product.id);

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            boxShadow: AppShadows.soft,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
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
                          style:
                          AppTextStyles.title.copyWith(fontSize: 15),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          product.presentation,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(fontSize: 12),
                        ),
                        if (product.brand.isNotEmpty &&
                            product.brand != 'S/m')
                          Text(
                            product.brand,
                            style: AppTextStyles.bodyMuted
                                .copyWith(fontSize: 13),
                          ),
                        const SizedBox(height: 2),
                        if (minPrice != null)
                          Text(
                            'desde ${CurrencyFormatter.mxn(minPrice)}',
                            style:
                            AppTextStyles.title.copyWith(fontSize: 15),
                          ),
                      ],
                    ),
                  ),
                  _AddButton(
                    inCart: inCart,
                    onTap: () => CartService.instance.add(product),
                  ),
                ],
              ),
              if (storeIds.isNotEmpty) ...[
                const SizedBox(height: 10),
                _AvailabilityChips(storeIds: storeIds),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _AddButton extends StatelessWidget {
  final bool inCart;
  final VoidCallback onTap;
  const _AddButton({required this.inCart, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: inCart ? AppColors.success : AppColors.charcoal,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            inCart ? Icons.check : Icons.add,
            color: Colors.white,
            size: 20,
          ),
        ),
      ),
    );
  }
}

/// Chips de las cadenas (no sucursales individuales) donde está disponible.
class _AvailabilityChips extends StatelessWidget {
  final List<String> storeIds;
  const _AvailabilityChips({required this.storeIds});

  @override
  Widget build(BuildContext context) {
    final repo = CatalogRepository.instance;

    // Agrupamos por cadena para no mostrar la misma cadena dos veces si
    // tienen varias sucursales (en este MVP solo hay 1 por cadena pero
    // protege para cuando sumemos más).
    final chains = <ChainModel>[];
    final seen = <String>{};
    for (final sid in storeIds) {
      final store = repo.findStoreById(sid);
      if (store?.chain == null) continue;
      if (seen.add(store!.chain!.id)) chains.add(store.chain!);
    }

    if (chains.isEmpty) return const SizedBox.shrink();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Icon(Icons.store_outlined,
            size: 14, color: AppColors.textTertiary),
        const SizedBox(width: 6),
        Text(
          'En:',
          style: AppTextStyles.caption.copyWith(fontSize: 12),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: chains
                  .map((c) => Padding(
                padding: const EdgeInsets.only(right: 6),
                child: _ChainChip(chain: c),
              ))
                  .toList(),
            ),
          ),
        ),
      ],
    );
  }
}

class _ChainChip extends StatelessWidget {
  final ChainModel chain;
  const _ChainChip({required this.chain});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: chain.logoColor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: chain.logoColor.withValues(alpha: 0.30),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 14,
            height: 14,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: chain.logoColor,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              chain.logoText,
              style: const TextStyle(
                fontFamily: 'Inter',
                color: Colors.white,
                fontSize: 8,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            chain.displayName,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: chain.logoColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewListBar extends StatelessWidget {
  final int itemCount;
  const _ViewListBar({required this.itemCount});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: ElevatedButton(
        onPressed: () =>
            MainShell.of(context)?.switchTab(MainShellTab.list),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accentBlue,
          minimumSize: const Size.fromHeight(54),
        ),
        child: Text('Ver Lista ($itemCount)'),
      ),
    );
  }
}