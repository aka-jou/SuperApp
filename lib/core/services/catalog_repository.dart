import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/product_model.dart';
import '../../models/store_model.dart';

/// Repository que centraliza el acceso al catálogo (productos, sucursales,
/// precios) desde Supabase, con cache en memoria para evitar llamadas
/// repetidas durante la sesión.
///
/// Patrón: singleton inicializado una vez al arranque (en SplashScreen).
class CatalogRepository {
  CatalogRepository._();
  static final CatalogRepository instance = CatalogRepository._();

  final SupabaseClient _supabase = Supabase.instance.client;

  // Cache en memoria. En producción se podría persistir con Hive para
  // evitar refetch entre arranques de la app.
  List<ChainModel> _chains = [];
  List<StoreModel> _stores = [];
  List<ProductModel> _products = [];

  /// Map<productId, Map<storeId, price>>
  Map<String, Map<String, double>> _pricesIndex = {};

  bool _initialized = false;
  bool get isInitialized => _initialized;

  /// Carga todo el catálogo desde Supabase. Llamar UNA SOLA VEZ al arranque.
  ///
  /// Para volúmenes mayores (>10K productos) habría que paginar.
  /// Con ~1,500 productos y ~3,000 precios, una sola consulta es viable.
  Future<void> loadAll() async {
    if (_initialized) return;

    try {
      // Cargamos en paralelo: cadenas, sucursales, productos y precios.
      final results = await Future.wait([
        _supabase.from('chains').select(),
        _supabase.from('stores').select(),
        _supabase.from('products').select(),
        _supabase.from('prices').select(),
      ]);

      _chains = (results[0] as List)
          .map((row) => ChainModel.fromJson(row as Map<String, dynamic>))
          .toList();

      // Hidratamos las stores con su ChainModel correspondiente.
      _stores = (results[1] as List).map((row) {
        var store =
        StoreModel.fromJson(row as Map<String, dynamic>);
        final chain = _chains
            .cast<ChainModel?>()
            .firstWhere((c) => c?.id == store.chainId, orElse: () => null);
        return store.copyWith(chain: chain);
      }).toList();

      _products = (results[2] as List)
          .map((row) =>
          ProductModel.fromJson(row as Map<String, dynamic>))
          .toList();

      // Indexamos los precios para lookup rápido.
      _pricesIndex = {};
      for (final row in (results[3] as List)) {
        final productId = row['product_id'] as String;
        final storeId = row['store_id'] as String;
        final price = (row['price'] as num).toDouble();
        _pricesIndex.putIfAbsent(productId, () => {})[storeId] = price;
      }

      _initialized = true;
      debugPrint(
          'CatalogRepository: ${_chains.length} cadenas, '
              '${_stores.length} sucursales, ${_products.length} productos, '
              '${_pricesIndex.values.fold(0, (s, m) => s + m.length)} precios');
    } catch (e, st) {
      debugPrint('Error cargando catálogo: $e\n$st');
      rethrow;
    }
  }

  // ===== Getters =====

  List<ChainModel> get chains => List.unmodifiable(_chains);
  List<StoreModel> get stores => List.unmodifiable(_stores);
  List<ProductModel> get products => List.unmodifiable(_products);

  /// Precio del producto en una sucursal específica. Null si no existe.
  double? priceAt({required String productId, required String storeId}) {
    return _pricesIndex[productId]?[storeId];
  }

  /// Map de todas las sucursales que tienen este producto y a qué precio.
  Map<String, double> pricesForProduct(String productId) {
    return Map.unmodifiable(_pricesIndex[productId] ?? const {});
  }

  /// Precio mínimo del producto entre todas las sucursales.
  double? minPriceFor(String productId) {
    final prices = _pricesIndex[productId];
    if (prices == null || prices.isEmpty) return null;
    return prices.values.reduce((a, b) => a < b ? a : b);
  }

  /// IDs de sucursales donde el producto está disponible.
  List<String> availableStoreIds(String productId) {
    return _pricesIndex[productId]?.keys.toList() ?? const [];
  }

  /// Búsqueda de productos por texto. Filtra por nombre, marca o categoría.
  List<ProductModel> searchProducts(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return products;
    return _products.where((p) {
      return p.name.toLowerCase().contains(q) ||
          p.brand.toLowerCase().contains(q) ||
          p.presentation.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q);
    }).toList();
  }

  /// Productos agrupados por categoría (para vista de categorías en buscador).
  Map<String, List<ProductModel>> productsByCategory() {
    final map = <String, List<ProductModel>>{};
    for (final p in _products) {
      map.putIfAbsent(p.category, () => []).add(p);
    }
    return map;
  }

  /// Busca un producto por id.
  ProductModel? findProductById(String id) {
    for (final p in _products) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Busca una sucursal por id.
  StoreModel? findStoreById(String id) {
    for (final s in _stores) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Busca una cadena por id.
  ChainModel? findChainById(String id) {
    for (final c in _chains) {
      if (c.id == id) return c;
    }
    return null;
  }
}