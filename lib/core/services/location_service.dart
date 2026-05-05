import 'dart:async';

import 'package:geolocator/geolocator.dart';

/// Resultado tipado de una solicitud de ubicación.
class LocationResult {
  final Position? position;
  final LocationError? error;
  final String? debugMessage;

  const LocationResult.success(this.position)
      : error = null,
        debugMessage = null;

  const LocationResult.failure(this.error, [this.debugMessage])
      : position = null;

  bool get isSuccess => position != null;
}

enum LocationError {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  timeout,
  unknown,
}

extension LocationErrorMessage on LocationError {
  String get userMessage {
    switch (this) {
      case LocationError.serviceDisabled:
        return 'El GPS está apagado. Actívalo para ver la ruta.';
      case LocationError.permissionDenied:
        return 'Necesitamos permiso de ubicación para mostrarte la ruta.';
      case LocationError.permissionDeniedForever:
        return 'El permiso de ubicación está bloqueado. Habilítalo desde Ajustes.';
      case LocationError.timeout:
        return 'No pudimos obtener tu ubicación. Asegúrate de tener buena señal e inténtalo de nuevo.';
      case LocationError.unknown:
        return 'Ocurrió un error inesperado. Inténtalo de nuevo.';
    }
  }
}

/// Wrapper sobre `Geolocator`.
///
/// Diseño: NUNCA propaga excepciones — todo error se traduce a un
/// `LocationResult.failure`. Esto evita que un fallo del plugin (timeout,
/// PlatformException, etc.) propague hasta el árbol de widgets y crashee
/// la app.
class LocationService {
  LocationService._();

  /// Obtiene la ubicación actual con manejo defensivo de todos los casos.
  ///
  /// Pasos:
  /// 1. Verifica que el GPS esté encendido.
  /// 2. Verifica/solicita permiso.
  /// 3. Intenta obtener la posición con un timeout manual (no del plugin).
  static Future<LocationResult> getCurrentPosition() async {
    // 1. ¿GPS encendido?
    bool serviceEnabled;
    try {
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
    } catch (e) {
      return LocationResult.failure(
        LocationError.unknown,
        'isLocationServiceEnabled threw: $e',
      );
    }
    if (!serviceEnabled) {
      return const LocationResult.failure(LocationError.serviceDisabled);
    }

    // 2. Permisos
    LocationPermission permission;
    try {
      permission = await Geolocator.checkPermission();
    } catch (e) {
      return LocationResult.failure(
        LocationError.unknown,
        'checkPermission threw: $e',
      );
    }

    if (permission == LocationPermission.denied) {
      try {
        permission = await Geolocator.requestPermission();
      } catch (e) {
        return LocationResult.failure(
          LocationError.unknown,
          'requestPermission threw: $e',
        );
      }
      if (permission == LocationPermission.denied) {
        return const LocationResult.failure(LocationError.permissionDenied);
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return const LocationResult.failure(
          LocationError.permissionDeniedForever);
    }

    // 3. Obtener posición. NO usamos `LocationSettings` con timeLimit
    // porque su API cambia entre versiones del plugin. Hacemos el timeout
    // manual con `.timeout()`, que es más portable.
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw TimeoutException('Location request timed out'),
      );
      return LocationResult.success(position);
    } on TimeoutException {
      // Plan B: si la posición precisa no llegó, intentamos la última
      // conocida — usualmente está disponible al instante.
      try {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) return LocationResult.success(last);
      } catch (_) {
        // ignoramos; vamos al fallback
      }
      return const LocationResult.failure(LocationError.timeout);
    } catch (e) {
      // Última defensa: cualquier otra excepción del plugin (PlatformException,
      // MissingPluginException, etc.) la convertimos en error tipado en lugar
      // de dejarla propagar y crashear la app.
      return LocationResult.failure(
        LocationError.unknown,
        'getCurrentPosition threw: $e',
      );
    }
  }

  /// Distancia en metros (línea recta) entre dos coordenadas.
  static double distanceMeters({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) {
    return Geolocator.distanceBetween(startLat, startLng, endLat, endLng);
  }

  /// Formatea metros a etiqueta amigable: "350 m" / "1.5 km" / "12.4 km".
  static String formatDistance(double meters) {
    if (meters < 1000) return '${meters.toStringAsFixed(0)} m';
    final km = meters / 1000;
    return '${km.toStringAsFixed(km < 10 ? 2 : 1)} km';
  }
}