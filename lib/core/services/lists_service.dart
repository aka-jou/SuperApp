import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/list_model.dart';

/// Servicio que persiste las listas de compras del usuario en disco.
///
/// Diseño:
/// - Usa `shared_preferences` (que ya está en el proyecto).
/// - Guarda las listas como un único string JSON bajo la key `saved_lists`.
///   Para escalas grandes (cientos de listas) habría que usar SQLite
///   o Hive, pero para esta app es suficiente y no añade dependencias.
/// - Expone un `ValueNotifier<List<ShoppingListModel>>` para que las
///   pantallas escuchen cambios y se redibujen automáticamente.
class ListsService {
  ListsService._();
  static final ListsService instance = ListsService._();

  static const String _kSavedLists = 'saved_lists';

  SharedPreferences? _prefs;

  /// Notifier que emite cada vez que cambian las listas.
  /// Las pantallas deben escucharlo con `ValueListenableBuilder`.
  final ValueNotifier<List<ShoppingListModel>> lists = ValueNotifier([]);

  /// Llamar una vez al arranque (en main()).
  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    await _load();
  }

  Future<void> _load() async {
    final raw = _prefs?.getString(_kSavedLists);
    if (raw == null || raw.isEmpty) {
      lists.value = [];
      return;
    }

    try {
      final decoded = jsonDecode(raw) as List;
      lists.value = decoded
          .map((item) =>
          ShoppingListModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error cargando listas guardadas: $e');
      lists.value = [];
    }
  }

  Future<void> _persist() async {
    final encoded =
    jsonEncode(lists.value.map((l) => l.toJson()).toList());
    await _prefs?.setString(_kSavedLists, encoded);
  }

  /// Guarda una lista nueva o actualiza una existente (matching por id).
  Future<void> upsert(ShoppingListModel list) async {
    final current = List<ShoppingListModel>.from(lists.value);
    final idx = current.indexWhere((l) => l.id == list.id);
    if (idx >= 0) {
      current[idx] = list;
    } else {
      current.add(list);
    }
    lists.value = current;
    await _persist();
  }

  /// Elimina una lista por id.
  Future<void> delete(String id) async {
    final current = List<ShoppingListModel>.from(lists.value);
    current.removeWhere((l) => l.id == id);
    lists.value = current;
    await _persist();
  }

  /// Busca una lista por id.
  ShoppingListModel? findById(String id) {
    for (final l in lists.value) {
      if (l.id == id) return l;
    }
    return null;
  }

  /// Agrega un registro de compra/cotización al historial de una lista.
  Future<void> addPurchaseRecord(
      String listId,
      PurchaseRecord record,
      ) async {
    final list = findById(listId);
    if (list == null) return;
    await upsert(list.withPurchase(record));
  }

  /// Total ahorrado en TODAS las listas guardadas.
  double get totalSavedAcrossAllLists =>
      lists.value.fold(0.0, (sum, l) => sum + l.totalSaved);

  /// Total gastado en TODAS las listas guardadas.
  double get totalSpentAcrossAllLists =>
      lists.value.fold(0.0, (sum, l) => sum + l.totalSpent);

  /// Genera un id único basado en timestamp.
  static String generateId() =>
      'list_${DateTime.now().millisecondsSinceEpoch}';

  /// Para pruebas / dev: borra todas las listas.
  Future<void> clear() async {
    lists.value = [];
    await _prefs?.remove(_kSavedLists);
  }
}