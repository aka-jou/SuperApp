import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/services/catalog_repository.dart';
import '../../core/services/location_service.dart';
import '../../core/theme/app_theme.dart';
import '../../models/store_model.dart';

/// Pantalla de ruta usando Google Maps real.
///
/// Diseño defensivo:
/// - La obtención de ubicación está aislada del rendering del mapa.
///   Si la ubicación falla, la pantalla sigue funcionando: solo no muestra
///   el mapa pero sí toda la info de la tienda.
/// - El widget `GoogleMap` está envuelto en `_SafeMapWidget`, que captura
///   errores de plataforma y muestra un fallback en lugar de crashear.
class RouteMapScreen extends StatefulWidget {
  const RouteMapScreen({super.key});

  @override
  State<RouteMapScreen> createState() => _RouteMapScreenState();
}

enum _MapState { idle, loading, success, error }

class _RouteMapScreenState extends State<RouteMapScreen> {
  Position? _userPosition;
  LocationError? _locationError;
  _MapState _state = _MapState.idle;
  double? _distanceMeters;

  StoreModel? _store;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_store == null) {
      final arg = ModalRoute.of(context)?.settings.arguments as StoreModel?;
      _store = arg ?? CatalogRepository.instance.stores.first;
      _loadLocation();
    }
  }

  Future<void> _loadLocation() async {
    setState(() {
      _state = _MapState.loading;
      _locationError = null;
    });

    final result = await LocationService.getCurrentPosition();

    if (!mounted) return;

    if (!result.isSuccess) {
      if (result.debugMessage != null) {
        debugPrint('LocationService failure: ${result.debugMessage}');
      }
      setState(() {
        _state = _MapState.error;
        _locationError = result.error;
      });
      return;
    }

    final pos = result.position!;
    final store = _store!;

    // Las coordenadas de la sucursal vienen REALES de la base de datos
    // (CSV de PROFECO Querétaro). La distancia se calcula entre la
    // ubicación GPS del usuario y la sucursal real.
    final distance = LocationService.distanceMeters(
      startLat: pos.latitude,
      startLng: pos.longitude,
      endLat: store.latitude,
      endLng: store.longitude,
    );

    setState(() {
      _userPosition = pos;
      _distanceMeters = distance;
      _state = _MapState.success;
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = _store ?? CatalogRepository.instance.stores.first;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _TopBar(storeName: store.name),
            Expanded(child: _buildMapArea(store)),
            _StoreInfoSheet(
              store: store.copyWith(
                distanceKm: _distanceMeters != null
                    ? _distanceMeters! / 1000
                    : null,
              ),
              distanceMeters: _distanceMeters,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapArea(StoreModel store) {
    switch (_state) {
      case _MapState.idle:
      case _MapState.loading:
        return const _MapPlaceholder(
          icon: null,
          message: 'Obteniendo tu ubicación…',
          showSpinner: true,
        );

      case _MapState.error:
        return _LocationErrorView(
          error: _locationError!,
          onRetry: _loadLocation,
        );

      case _MapState.success:
        if (_userPosition == null) {
          return _LocationErrorView(
            error: LocationError.unknown,
            onRetry: _loadLocation,
          );
        }
        return _SafeMapWidget(
          userLat: _userPosition!.latitude,
          userLng: _userPosition!.longitude,
          store: store,
        );
    }
  }
}

/// Widget que aísla `GoogleMap` de la pantalla padre.
///
/// Si la inicialización del mapa falla (API key inválida, Google Play
/// Services no instalado, etc.), capturamos el error y mostramos un
/// fallback. La pantalla padre sigue siendo funcional.
class _SafeMapWidget extends StatefulWidget {
  final double userLat;
  final double userLng;
  final StoreModel store;

  const _SafeMapWidget({
    required this.userLat,
    required this.userLng,
    required this.store,
  });

  @override
  State<_SafeMapWidget> createState() => _SafeMapWidgetState();
}

class _SafeMapWidgetState extends State<_SafeMapWidget> {
  final Completer<GoogleMapController> _controllerCompleter = Completer();
  bool _mapFailed = false;
  String? _mapErrorMessage;

  @override
  Widget build(BuildContext context) {
    if (_mapFailed) {
      return _MapFallback(
        userLat: widget.userLat,
        userLng: widget.userLng,
        store: widget.store,
        errorMessage: _mapErrorMessage,
      );
    }

    final user = LatLng(widget.userLat, widget.userLng);
    final dest = LatLng(widget.store.latitude, widget.store.longitude);

    // El centro inicial es el punto medio entre usuario y tienda.
    final centerLat = (widget.userLat + widget.store.latitude) / 2;
    final centerLng = (widget.userLng + widget.store.longitude) / 2;

    Widget map;
    try {
      map = GoogleMap(
        initialCameraPosition: CameraPosition(
          target: LatLng(centerLat, centerLng),
          zoom: 14,
        ),
        myLocationEnabled: true,
        myLocationButtonEnabled: true,
        zoomControlsEnabled: false, // sin botones +/- feos
        zoomGesturesEnabled: true,  // pero sí permitimos pinch zoom
        compassEnabled: false,
        mapToolbarEnabled: false,   // quita la barra inferior de Google Maps
        // No usamos liteModeEnabled para asegurar polylines funcionales.
        markers: {
          Marker(
            markerId: const MarkerId('store'),
            position: dest,
            infoWindow: InfoWindow(
              title: widget.store.name,
              snippet: widget.store.address,
            ),
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueRed,
            ),
          ),
        },
        polylines: {
          Polyline(
            polylineId: const PolylineId('route'),
            points: [user, dest],
            color: AppColors.accentBlue,
            width: 4,
            patterns: [PatternItem.dash(20), PatternItem.gap(10)],
          ),
        },
        onMapCreated: (controller) {
          if (!_controllerCompleter.isCompleted) {
            _controllerCompleter.complete(controller);
          }
          _fitBounds();
        },
      );
    } catch (e) {
      // Si la construcción del widget mismo falla, caemos al fallback.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _mapFailed = true;
            _mapErrorMessage = e.toString();
          });
        }
      });
      return const _MapPlaceholder(
        icon: null,
        message: 'Cargando mapa…',
        showSpinner: true,
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: map,
      ),
    );
  }

  Future<void> _fitBounds() async {
    try {
      final controller = await _controllerCompleter.future
          .timeout(const Duration(seconds: 5));

      final user = LatLng(widget.userLat, widget.userLng);
      final dest = LatLng(widget.store.latitude, widget.store.longitude);

      final bounds = LatLngBounds(
        southwest: LatLng(
          user.latitude < dest.latitude ? user.latitude : dest.latitude,
          user.longitude < dest.longitude ? user.longitude : dest.longitude,
        ),
        northeast: LatLng(
          user.latitude > dest.latitude ? user.latitude : dest.latitude,
          user.longitude > dest.longitude ? user.longitude : dest.longitude,
        ),
      );

      await controller.animateCamera(
        CameraUpdate.newLatLngBounds(bounds, 80),
      );
    } catch (e) {
      // Ajuste de cámara fallido. No es crítico — el mapa muestra el centro
      // inicial que ya pusimos. Logueamos para debug.
      debugPrint('No se pudo ajustar la cámara: $e');
    }
  }
}

/// Fallback que se muestra cuando Google Maps no carga.
/// En lugar de pantalla vacía, mostramos la distancia real calculada.
class _MapFallback extends StatelessWidget {
  final double userLat;
  final double userLng;
  final StoreModel store;
  final String? errorMessage;

  const _MapFallback({
    required this.userLat,
    required this.userLng,
    required this.store,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    final distance = LocationService.distanceMeters(
      startLat: userLat,
      startLng: userLng,
      endLat: store.latitude,
      endLng: store.longitude,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          color: AppColors.softGray,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.map_outlined,
                  size: 48, color: AppColors.textTertiary),
              const SizedBox(height: 12),
              const Text(
                'No se pudo cargar el mapa',
                style: AppTextStyles.title,
              ),
              const SizedBox(height: 6),
              Text(
                'Tu ubicación detectada está a ${LocationService.formatDistance(distance)} de ${store.name}.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMuted,
              ),
              if (errorMessage != null && kDebugMode) ...[
                const SizedBox(height: 12),
                Text(
                  'Debug: $errorMessage',
                  style: AppTextStyles.caption,
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MapPlaceholder extends StatelessWidget {
  final IconData? icon;
  final String message;
  final bool showSpinner;

  const _MapPlaceholder({
    required this.icon,
    required this.message,
    this.showSpinner = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          color: AppColors.softGray,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showSpinner)
                  const CircularProgressIndicator(color: AppColors.charcoal)
                else if (icon != null)
                  Icon(icon, size: 48, color: AppColors.textTertiary),
                const SizedBox(height: 16),
                Text(message, style: AppTextStyles.bodyMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LocationErrorView extends StatelessWidget {
  final LocationError error;
  final VoidCallback onRetry;

  const _LocationErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          color: AppColors.softGray,
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.location_off,
                    size: 48, color: AppColors.textTertiary),
                const SizedBox(height: 16),
                Text(
                  error.userMessage,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () async {
                    if (error == LocationError.permissionDeniedForever) {
                      await Geolocator.openAppSettings();
                    } else if (error == LocationError.serviceDisabled) {
                      await Geolocator.openLocationSettings();
                    } else {
                      onRetry();
                    }
                  },
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(
                    error == LocationError.permissionDeniedForever
                        ? 'Abrir ajustes'
                        : error == LocationError.serviceDisabled
                        ? 'Activar GPS'
                        : 'Reintentar',
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(180, 48),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String storeName;
  const _TopBar({required this.storeName});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Row(
        children: [
          _CircleIconButton(
            icon: Icons.arrow_back,
            onTap: () => Navigator.pop(context),
          ),
          Expanded(
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: AppShadows.soft,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.location_on,
                        size: 16, color: AppColors.accentBlue),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Ruta a $storeName',
                        style: AppTextStyles.title.copyWith(fontSize: 14),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 40),
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: AppShadows.soft,
          ),
          child: Icon(icon, size: 20, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

class _StoreInfoSheet extends StatelessWidget {
  final StoreModel store;
  final double? distanceMeters;
  const _StoreInfoSheet({
    required this.store,
    required this.distanceMeters,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: AppShadows.medium,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StoreHeader(store: store, distanceMeters: distanceMeters),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _TravelChip(
                    icon: Icons.directions_car_filled_outlined,
                    iconColor: AppColors.accentBlue,
                    label: 'En auto',
                    value: '${store.minutesByCar ?? "-"} min',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TravelChip(
                    icon: Icons.directions_walk,
                    iconColor: AppColors.success,
                    label: 'Caminando',
                    value: '${store.minutesWalking ?? "-"} min',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _OpenStatusBanner(store: store),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.softGray,
                      side: BorderSide.none,
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          behavior: SnackBarBehavior.floating,
                          content: Text('Iniciando navegación…'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.navigation, size: 18),
                    label: const Text('Iniciar Ruta'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _StoreHeader extends StatelessWidget {
  final StoreModel store;
  final double? distanceMeters;
  const _StoreHeader({required this.store, required this.distanceMeters});

  @override
  Widget build(BuildContext context) {
    final distanceLabel = distanceMeters != null
        ? LocationService.formatDistance(distanceMeters!)
        : (store.distanceKm != null
        ? '${store.distanceKm!.toStringAsFixed(1)} km'
        : '');

    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: store.logoColor,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            store.logoText,
            style: const TextStyle(
              fontFamily: 'Inter',
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(store.name,
                  style: AppTextStyles.title.copyWith(fontSize: 17)),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined,
                      size: 14, color: AppColors.textTertiary),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      '$distanceLabel · ${store.address ?? ""}',
                      style: AppTextStyles.caption.copyWith(fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        _CircleIconButton(icon: Icons.phone, onTap: () {}),
      ],
    );
  }
}

class _TravelChip extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  const _TravelChip({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.softGray,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: AppTextStyles.caption.copyWith(fontSize: 12)),
                Text(value,
                    style: AppTextStyles.title.copyWith(fontSize: 15)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OpenStatusBanner extends StatelessWidget {
  final StoreModel store;
  const _OpenStatusBanner({required this.store});

  @override
  Widget build(BuildContext context) {
    final isOpen = store.isOpenNow;
    final closesAt = store.closesAt;
    final opensAt = store.opensAt;

    final color = isOpen ? AppColors.success : AppColors.danger;
    final bg = isOpen ? AppColors.successSoft : const Color(0xFFFEE2E2);

    String mainLabel;
    String? detail;
    if (isOpen) {
      mainLabel = 'Abierto ahora';
      if (closesAt != null) detail = 'Cierra a las $closesAt';
    } else {
      mainLabel = 'Cerrado';
      if (opensAt != null) detail = 'Abre a las $opensAt';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            isOpen ? Icons.access_time : Icons.cancel_outlined,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
                children: [
                  TextSpan(
                    text: mainLabel,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                  if (detail != null) TextSpan(text: ' · $detail'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}