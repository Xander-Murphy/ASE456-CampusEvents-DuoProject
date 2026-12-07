import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/geo_point.dart';

/// An OpenStreetMap map with an optional red pin.
///
/// Used both for the full-screen picker and for the small preview in the
/// event form, so both look the same. It's the only place that converts
/// between the app's [GeoPoint] and the map library's [LatLng], which keeps
/// the rest of the app independent of flutter_map (Encapsulation).
class LocationMap extends StatelessWidget {
  const LocationMap({
    super.key,
    required this.center,
    required this.zoom,
    this.pin,
    this.controller,
    this.onTap,
    this.interactive = true,
  });

  final GeoPoint center;
  final double zoom;
  final GeoPoint? pin;
  final MapController? controller;

  /// Called with the tapped spot when the student taps the map.
  final ValueChanged<GeoPoint>? onTap;

  /// False for a still preview that can't be dragged or zoomed.
  final bool interactive;

  /// OpenStreetMap's tile server. Its usage policy asks apps to identify
  /// themselves (userAgentPackageName) and to show the attribution below.
  static const String _tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String _userAgentPackageName = 'com.example.campus_event_planner';

  static LatLng toLatLng(GeoPoint point) => LatLng(point.latitude, point.longitude);

  static GeoPoint toGeoPoint(LatLng point) =>
      GeoPoint(point.latitude, point.longitude);

  @override
  Widget build(BuildContext context) {
    final pinPoint = pin;
    final tap = onTap;

    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: toLatLng(center),
        initialZoom: zoom,
        interactionOptions: InteractionOptions(
          // Rotating is off: it's easy to do by accident and rarely useful.
          flags: interactive
              ? InteractiveFlag.all & ~InteractiveFlag.rotate
              : InteractiveFlag.none,
        ),
        onTap: tap == null ? null : (_, point) => tap(toGeoPoint(point)),
      ),
      children: [
        TileLayer(
          urlTemplate: _tileUrl,
          userAgentPackageName: _userAgentPackageName,
        ),
        if (pinPoint != null)
          MarkerLayer(
            markers: [
              Marker(
                point: toLatLng(pinPoint),
                width: 44,
                height: 44,
                // The pin's tip, not its middle, sits on the spot.
                alignment: Alignment.topCenter,
                child: Icon(
                  Icons.location_pin,
                  size: 44,
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ),
        SimpleAttributionWidget(
          source: const Text('OpenStreetMap contributors'),
        ),
      ],
    );
  }
}
