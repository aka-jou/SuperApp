import '../../models/list_model.dart';
import '../../models/store_model.dart';
import 'catalog_repository.dart';

/// Resultado de cotizar la lista en una sucursal específica.
class StoreQuote {
  final StoreModel store;
  final double totalPrice;
  final int availableProducts;
  final int totalProducts;
  final List<String> missingProducts;
  final bool isWinner;

  StoreQuote({
    required this.store,
    required this.totalPrice,
    required this.availableProducts,
    required this.totalProducts,
    required this.missingProducts,
    this.isWinner = false,
  });

  bool get isComplete => availableProducts == totalProducts;

  String? get missingLabel {
    if (missingProducts.isEmpty) return null;
    if (missingProducts.length == 1) {
      return 'Falta: ${missingProducts.first}';
    }
    if (missingProducts.length <= 3) {
      return 'Faltan: ${missingProducts.join(", ")}';
    }
    return 'Faltan ${missingProducts.length} productos';
  }

  StoreQuote copyWith({bool? isWinner}) => StoreQuote(
    store: store,
    totalPrice: totalPrice,
    availableProducts: availableProducts,
    totalProducts: totalProducts,
    missingProducts: missingProducts,
    isWinner: isWinner ?? this.isWinner,
  );
}

class QuoteResult {
  final List<StoreQuote> quotes;
  final double maxSavings;

  QuoteResult({required this.quotes, required this.maxSavings});

  bool get isEmpty => quotes.isEmpty;
}

/// Motor de cotización.
///
/// Reglas:
/// 1. Para cada sucursal disponible, suma (precio × cantidad) de los productos
///    del carrito que tenga.
/// 2. Excluye sucursales sin ningún producto del carrito.
/// 3. Ordena: primero las más completas, en empate las más baratas.
/// 4. La primera ordenada es la GANADORA.
/// 5. Ahorro máximo = diferencia entre la sucursal más cara y la ganadora,
///    pero solo entre sucursales con la misma completitud.
class QuoteEngine {
  QuoteEngine._();

  static QuoteResult quote({
    required ShoppingListModel list,
    List<StoreModel>? availableStores,
  }) {
    final stores =
        availableStores ?? CatalogRepository.instance.stores;
    final items = list.items;

    if (items.isEmpty) {
      return QuoteResult(quotes: [], maxSavings: 0);
    }

    final totalProducts = items.length;
    final repo = CatalogRepository.instance;

    // Cotizamos cada sucursal
    final rawQuotes = stores.map((store) {
      double total = 0;
      int available = 0;
      final missing = <String>[];

      for (final item in items) {
        final price = repo.priceAt(
          productId: item.product.id,
          storeId: store.id,
        );
        if (price != null) {
          total += price * item.quantity;
          available++;
        } else {
          missing.add(item.product.name);
        }
      }

      return StoreQuote(
        store: store,
        totalPrice: total,
        availableProducts: available,
        totalProducts: totalProducts,
        missingProducts: missing,
      );
    }).where((q) => q.availableProducts > 0).toList();

    if (rawQuotes.isEmpty) {
      return QuoteResult(quotes: [], maxSavings: 0);
    }

    rawQuotes.sort((a, b) {
      final completionDiff =
      b.availableProducts.compareTo(a.availableProducts);
      if (completionDiff != 0) return completionDiff;
      return a.totalPrice.compareTo(b.totalPrice);
    });

    final ranked = <StoreQuote>[];
    for (var i = 0; i < rawQuotes.length; i++) {
      ranked.add(rawQuotes[i].copyWith(isWinner: i == 0));
    }

    final winner = ranked.first;
    final comparable = ranked
        .where((q) => q.availableProducts == winner.availableProducts)
        .toList();
    double maxSavings = 0;
    if (comparable.length > 1) {
      final maxPrice = comparable
          .map((q) => q.totalPrice)
          .reduce((a, b) => a > b ? a : b);
      maxSavings = maxPrice - winner.totalPrice;
    }

    return QuoteResult(quotes: ranked, maxSavings: maxSavings);
  }
}