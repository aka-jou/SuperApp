import 'package:flutter/material.dart';

/// Cadena comercial (Walmart, Soriana, etc.).
class ChainModel {
  final String id;
  final String name;
  final String displayName;
  final String logoText;
  final Color logoColor;

  const ChainModel({
    required this.id,
    required this.name,
    required this.displayName,
    required this.logoText,
    required this.logoColor,
  });

  factory ChainModel.fromJson(Map<String, dynamic> json) => ChainModel(
    id: json['id'] as String,
    name: json['name'] as String? ?? '',
    displayName: json['display_name'] as String? ?? '',
    logoText: json['logo_text'] as String? ?? '?',
    logoColor: _parseColor(json['logo_color'] as String?),
  );

  static Color _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return const Color(0xFF6B7280);
    final cleaned = hex.replaceAll('#', '');
    final value = int.tryParse(cleaned, radix: 16);
    if (value == null) return const Color(0xFF6B7280);
    // Aseguramos canal alfa
    if (cleaned.length == 6) return Color(0xFF000000 | value);
    return Color(value);
  }
}

/// Sucursal con coordenadas reales.
class StoreModel {
  final String id;
  final String chainId;
  final String name;
  final String? address;
  final String? state;
  final String? municipality;
  final double latitude;
  final double longitude;

  /// Distancia en KM desde la ubicación del usuario.
  /// Se calcula en runtime, no viene de la BD.
  final double? distanceKm;

  /// Estos los seguimos teniendo en datos derivados del horario
  /// (en producción real vendrían de la BD por sucursal).
  final String? closesAt;
  final String? opensAt;

  /// Cadena comercial asociada (se hidrata después de cargar las cadenas).
  final ChainModel? chain;

  const StoreModel({
    required this.id,
    required this.chainId,
    required this.name,
    this.address,
    this.state,
    this.municipality,
    required this.latitude,
    required this.longitude,
    this.distanceKm,
    this.closesAt,
    this.opensAt,
    this.chain,
  });

  /// Tiempo estimado en auto (minutos), calculado desde la distancia.
  /// Asume velocidad promedio urbana de 30 km/h.
  int? get minutesByCar {
    if (distanceKm == null) return null;
    return (distanceKm! / 30 * 60).round();
  }

  /// Tiempo estimado caminando (minutos).
  /// Asume 5 km/h.
  int? get minutesWalking {
    if (distanceKm == null) return null;
    return (distanceKm! / 5 * 60).round();
  }

  /// ¿Está abierto ahora? Compara hora actual con horario.
  /// Si no hay horario configurado, asume que está abierto.
  bool get isOpenNow {
    if (opensAt == null || closesAt == null) return true;
    final now = DateTime.now();
    final openParts = opensAt!.split(':');
    final closeParts = closesAt!.split(':');
    if (openParts.length != 2 || closeParts.length != 2) return true;

    final openMinutes =
        int.parse(openParts[0]) * 60 + int.parse(openParts[1]);
    final closeMinutes =
        int.parse(closeParts[0]) * 60 + int.parse(closeParts[1]);
    final currentMinutes = now.hour * 60 + now.minute;

    return currentMinutes >= openMinutes && currentMinutes < closeMinutes;
  }

  /// Copy con campos actualizados (para añadir distanceKm tras geocoding).
  StoreModel copyWith({
    double? distanceKm,
    ChainModel? chain,
    String? closesAt,
    String? opensAt,
  }) {
    return StoreModel(
      id: id,
      chainId: chainId,
      name: name,
      address: address,
      state: state,
      municipality: municipality,
      latitude: latitude,
      longitude: longitude,
      distanceKm: distanceKm ?? this.distanceKm,
      closesAt: closesAt ?? this.closesAt,
      opensAt: opensAt ?? this.opensAt,
      chain: chain ?? this.chain,
    );
  }

  /// Para compatibilidad con código viejo.
  String get logoText => chain?.logoText ?? '?';
  Color get logoColor => chain?.logoColor ?? const Color(0xFF6B7280);
  String get displayChainName => chain?.displayName ?? chainId;

  factory StoreModel.fromJson(Map<String, dynamic> json) => StoreModel(
    id: json['id'] as String,
    chainId: json['chain_id'] as String,
    name: json['name'] as String? ?? '',
    address: json['address'] as String?,
    state: json['state'] as String?,
    municipality: json['municipality'] as String?,
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    closesAt: json['closes_at'] as String?,
    opensAt: json['opens_at'] as String?,
  );
}