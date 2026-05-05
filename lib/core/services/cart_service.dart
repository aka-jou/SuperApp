import 'package:flutter/foundation.dart';

import '../../models/list_model.dart';
import '../../models/product_model.dart';

/// Estado global del carrito/lista en construcción.
///
/// Singleton ligero con `ValueNotifier` para evitar meter Provider/Riverpod
/// en este prototipo. Cuando escales, conviértelo en un repositorio inyectado.
///
/// Uso:
/// ```dart
/// ValueListenableBuilder<ShoppingListModel>(
///   valueListenable: CartService.instance.list,
///   builder: (_, cart, __) => Text('${cart.totalUnits} items'),
/// );
/// ```
class CartService {
  CartService._();
  static final CartService instance = CartService._();

  final ValueNotifier<ShoppingListModel> list = ValueNotifier(
    ShoppingListModel(id: 'cart', name: 'Mi lista'),
  );

  /// Agrega un producto. Si ya existe, incrementa la cantidad.
  void add(ProductModel product) {
    final current = list.value;
    final idx =
    current.items.indexWhere((it) => it.product.id == product.id);
    final newItems = List<ShoppingListItem>.from(current.items);

    if (idx >= 0) {
      newItems[idx].quantity++;
    } else {
      newItems.add(ShoppingListItem(product: product));
    }

    _emit(current, newItems);
  }

  void increment(String productId) {
    final current = list.value;
    final idx =
    current.items.indexWhere((it) => it.product.id == productId);
    if (idx < 0) return;
    final newItems = List<ShoppingListItem>.from(current.items);
    newItems[idx].quantity++;
    _emit(current, newItems);
  }

  /// Decrementa; si llega a 0 elimina el item.
  void decrement(String productId) {
    final current = list.value;
    final idx =
    current.items.indexWhere((it) => it.product.id == productId);
    if (idx < 0) return;
    final newItems = List<ShoppingListItem>.from(current.items);
    if (newItems[idx].quantity > 1) {
      newItems[idx].quantity--;
    } else {
      newItems.removeAt(idx);
    }
    _emit(current, newItems);
  }

  void remove(String productId) {
    final current = list.value;
    final newItems =
    current.items.where((it) => it.product.id != productId).toList();
    _emit(current, newItems);
  }

  /// ¿El producto ya está en el carrito?
  bool contains(String productId) {
    return list.value.items.any((it) => it.product.id == productId);
  }

  /// Cantidad de un producto en el carrito (0 si no está).
  int quantityOf(String productId) {
    final idx =
    list.value.items.indexWhere((it) => it.product.id == productId);
    return idx >= 0 ? list.value.items[idx].quantity : 0;
  }

  void clear() {
    _emit(list.value, []);
  }

  void replaceWith(ShoppingListModel source) {
    final newItems = source.items
        .map((it) => ShoppingListItem(
      product: it.product,
      quantity: it.quantity,
    ))
        .toList();
    list.value = ShoppingListModel(
      id: 'cart',
      name: list.value.name,
      items: newItems,
    );
  }
  /// `ValueNotifier` requiere que la instancia cambie para emitir;
  /// por eso construimos un nuevo `ShoppingListModel`.
  void _emit(ShoppingListModel current, List<ShoppingListItem> items) {
    list.value = ShoppingListModel(
      id: current.id,
      name: current.name,
      items: items,
    );
  }
}