import '../core/services/catalog_repository.dart';
import 'product_model.dart';

/// Item dentro de una lista (producto + cantidad).
class ShoppingListItem {
  final ProductModel product;
  int quantity;

  ShoppingListItem({
    required this.product,
    this.quantity = 1,
  });

  /// Subtotal de este ítem usando el precio mínimo (el más bajo entre
  /// sucursales). El precio real depende de dónde compres — esto es
  /// solo una estimación para mostrar en carrito.
  double get subtotal {
    final minPrice =
        CatalogRepository.instance.minPriceFor(product.id) ?? 0;
    return minPrice * quantity;
  }

  Map<String, dynamic> toJson() => {
    'productId': product.id,
    'quantity': quantity,
  };

  /// Reconstruye un item desde JSON. Devuelve null si el producto ya no
  /// existe en el catálogo (caso edge: producto descontinuado).
  static ShoppingListItem? fromJson(Map<String, dynamic> json) {
    final id = json['productId'] as String?;
    if (id == null) return null;

    final product = CatalogRepository.instance.findProductById(id);
    if (product == null) return null;

    return ShoppingListItem(
      product: product,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
    );
  }
}

/// Registro de compra/cotización del historial de una lista.
class PurchaseRecord {
  final DateTime date;
  final String storeId;
  final String storeName;
  final double amountPaid;
  final double savings;

  PurchaseRecord({
    required this.date,
    required this.storeId,
    required this.storeName,
    required this.amountPaid,
    required this.savings,
  });

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'storeId': storeId,
    'storeName': storeName,
    'amountPaid': amountPaid,
    'savings': savings,
  };

  factory PurchaseRecord.fromJson(Map<String, dynamic> json) =>
      PurchaseRecord(
        date: DateTime.parse(json['date'] as String),
        storeId: json['storeId'] as String,
        storeName: json['storeName'] as String,
        amountPaid: (json['amountPaid'] as num).toDouble(),
        savings: (json['savings'] as num).toDouble(),
      );
}

/// Lista de compras del usuario.
class ShoppingListModel {
  final String id;
  final String name;
  final List<ShoppingListItem> items;
  final DateTime createdAt;
  final List<PurchaseRecord> history;
  final int? _productCountOverride;

  ShoppingListModel({
    required this.id,
    required this.name,
    List<ShoppingListItem>? items,
    DateTime? createdAt,
    List<PurchaseRecord>? history,
    int? productCount,
  })  : items = items ?? [],
        createdAt = createdAt ?? DateTime.now(),
        history = history ?? [],
        _productCountOverride = productCount;

  int get productCount => _productCountOverride ?? items.length;

  int get totalUnits => items.fold(0, (sum, it) => sum + it.quantity);

  double get subtotal => items.fold(0.0, (sum, it) => sum + it.subtotal);

  double get totalSaved =>
      history.fold(0.0, (sum, r) => sum + r.savings);

  double get totalSpent =>
      history.fold(0.0, (sum, r) => sum + r.amountPaid);

  int get timesUsed => history.length;

  DateTime? get lastUsed =>
      history.isEmpty ? null : history.last.date;

  ShoppingListModel duplicate({
    required String newId,
    required String newName,
  }) {
    return ShoppingListModel(
      id: newId,
      name: newName,
      items: items
          .map((it) => ShoppingListItem(
        product: it.product,
        quantity: it.quantity,
      ))
          .toList(),
    );
  }

  ShoppingListModel withPurchase(PurchaseRecord record) {
    return ShoppingListModel(
      id: id,
      name: name,
      items: items,
      createdAt: createdAt,
      history: [...history, record],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'items': items.map((it) => it.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'history': history.map((r) => r.toJson()).toList(),
  };

  factory ShoppingListModel.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List?) ?? [];
    final items = rawItems
        .map((raw) =>
        ShoppingListItem.fromJson(raw as Map<String, dynamic>))
        .whereType<ShoppingListItem>()
        .toList();

    final rawHistory = (json['history'] as List?) ?? [];
    final history = rawHistory
        .map((raw) =>
        PurchaseRecord.fromJson(raw as Map<String, dynamic>))
        .toList();

    return ShoppingListModel(
      id: json['id'] as String,
      name: json['name'] as String,
      items: items,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      history: history,
    );
  }
}