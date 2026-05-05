import 'package:flutter/material.dart';

/// Producto del catálogo.
///
/// Los precios YA NO viven aquí. Ahora hay una tabla `prices` en Supabase
/// con la relación product+store+price, y un cache local en `PriceRepository`.
class ProductModel {
  final String id;
  final String name;
  final String presentation;
  final String brand;
  final String category;

  const ProductModel({
    required this.id,
    required this.name,
    required this.presentation,
    required this.brand,
    required this.category,
  });

  /// Texto descriptivo legible para mostrar en UI.
  /// Ej: "Aceite — Botella 850 Ml. Vegetal · Precíssimo"
  String get displayName {
    final parts = <String>[name];
    if (presentation.isNotEmpty) parts.add(presentation);
    return parts.join(' · ');
  }

  /// Ícono según categoría — para mostrar en las listas mientras no
  /// tengamos imágenes reales. Mapeo aproximado por palabras clave.
  IconData get icon {
    final c = category.toLowerCase();
    if (c.contains('hortaliza') || c.contains('fruta')) {
      return Icons.eco_outlined;
    }
    if (c.contains('leche') || c.contains('lácte')) {
      return Icons.local_drink_outlined;
    }
    if (c.contains('pan')) return Icons.bakery_dining_outlined;
    if (c.contains('huevo')) return Icons.egg_outlined;
    if (c.contains('aceite') || c.contains('grasa')) {
      return Icons.water_drop_outlined;
    }
    if (c.contains('arroz') || c.contains('legumbre') ||
        c.contains('cereal')) {
      return Icons.grain_outlined;
    }
    if (c.contains('carne') || c.contains('ave') || c.contains('pescado')) {
      return Icons.restaurant_outlined;
    }
    if (c.contains('refresco') || c.contains('agua') ||
        c.contains('bebida')) {
      return Icons.local_drink_outlined;
    }
    if (c.contains('cerveza') || c.contains('vino') ||
        c.contains('licor')) {
      return Icons.wine_bar_outlined;
    }
    if (c.contains('detergente') || c.contains('limpieza')) {
      return Icons.cleaning_services_outlined;
    }
    if (c.contains('papel') || c.contains('higiene')) {
      return Icons.dry_cleaning_outlined;
    }
    if (c.contains('eléctric') || c.contains('aparat')) {
      return Icons.electrical_services_outlined;
    }
    if (c.contains('electrónic')) return Icons.tv_outlined;
    if (c.contains('juguete') || c.contains('esparcimiento')) {
      return Icons.toys_outlined;
    }
    if (c.contains('cuidado personal') || c.contains('belleza')) {
      return Icons.face_outlined;
    }
    if (c.contains('chocolate') || c.contains('golosin')) {
      return Icons.cookie_outlined;
    }
    if (c.contains('café')) return Icons.coffee_outlined;
    if (c.contains('condiment')) return Icons.kitchen_outlined;
    return Icons.shopping_basket_outlined;
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) => ProductModel(
    id: json['id'] as String,
    name: json['name'] as String? ?? '',
    presentation: json['presentation'] as String? ?? '',
    brand: json['brand'] as String? ?? '',
    category: json['category'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'presentation': presentation,
    'brand': brand,
    'category': category,
  };
}