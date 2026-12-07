import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:provider/provider.dart';

import '../models/geo_point.dart';
import '../services/place_search_service.dart';
import '../widgets/location_map.dart';

/// What the student chose on [LocationPickerScreen].
class PickedLocation {
  const PickedLocation({required this.name, this.point});

  /// The place's name, e.g. "Engineering Building, Room 204". May be empty
  /// if the student only dropped a pin.
  final String name;

  /// Where the pin is, or null if the student only typed a name.
  final GeoPoint? point;
}

/// Full-screen map for choosing where an event happens: search for a place
/// or tap the map to drop a pin, then name it.
class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({
    super.key,
    this.initialName = '',
    this.initialPoint,
    this.suggestedCenter,
  });

  final String initialName;

  /// The event's current pin, if it has one.
  final GeoPoint? initialPoint;

  /// Where to start when the event has no pin yet, e.g. the last place the
  /// student pinned (usually their campus).
  final GeoPoint? suggestedCenter;

  /// Where the map starts when nothing better is known: the middle of the
  /// US, zoomed out. Change this to your campus to always start there.
  static const GeoPoint fallbackCenter = GeoPoint(39.8283, -98.5795);

  /// Opens the picker. Returns null if the student backs out.
  static Future<PickedLocation?> open(
    BuildContext context, {
    String initialName = '',
    GeoPoint? initialPoint,
    GeoPoint? suggestedCenter,
  }) {
    return Navigator.of(context).push<PickedLocation>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => LocationPickerScreen(
          initialName: initialName,
          initialPoint: initialPoint,
          suggestedCenter: suggestedCenter,
        ),
      ),
    );
  }

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  static const double _streetZoom = 17;
  static const double _countryZoom = 4;

  final _mapController = MapController();
  final _searchController = TextEditingController();
  late final TextEditingController _nameController;

  GeoPoint? _pin;
  List<PlaceResult> _results = [];
  bool _searching = false;
  String? _searchMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _pin = widget.initialPoint;
  }

  @override
  void dispose() {
    _mapController.dispose();
    _searchController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  GeoPoint get _startCenter =>
      widget.initialPoint ??
      widget.suggestedCenter ??
      LocationPickerScreen.fallbackCenter;

  double get _startZoom =>
      (widget.initialPoint ?? widget.suggestedCenter) != null
          ? _streetZoom
          : _countryZoom;

  bool get _canSave => _pin != null || _nameController.text.trim().isNotEmpty;

  Future<void> _search() async {
    final query = _searchController.text.trim();
    if (query.isEmpty || _searching) return;
    FocusScope.of(context).unfocus();

    final service = context.read<PlaceSearchService>();
    final near = LocationMap.toGeoPoint(_mapController.camera.center);
    setState(() {
      _searching = true;
      _searchMessage = null;
    });

    try {
      final results = await service.search(query, near: near);
      if (!mounted) return;
      setState(() {
        _results = results;
        if (results.isEmpty) _searchMessage = 'No places found. Try another name.';
      });
    } on PlaceSearchException catch (e) {
      if (!mounted) return;
      setState(() => _searchMessage = e.message);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _choose(PlaceResult result) {
    setState(() {
      _pin = result.point;
      _results = [];
      // Keep a name the student already typed (e.g. a room number).
      if (_nameController.text.trim().isEmpty) {
        _nameController.text = result.name;
      }
    });
    _mapController.move(LocationMap.toLatLng(result.point), _streetZoom);
  }

  void _dropPin(GeoPoint point) {
    setState(() {
      _pin = point;
      _results = [];
    });
  }

  void _save() {
    Navigator.of(context).pop(
      PickedLocation(name: _nameController.text.trim(), point: _pin),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose location'),
        actions: [
          if (_pin != null)
            TextButton(
              onPressed: () => setState(() => _pin = null),
              child: const Text('Remove pin'),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: 'Search for a building or place',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : IconButton(
                        tooltip: 'Search',
                        icon: const Icon(Icons.arrow_forward),
                        onPressed: _search,
                      ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          if (_searchMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(_searchMessage!, style: TextStyle(color: scheme.error)),
            ),
          Expanded(
            child: Stack(
              children: [
                LocationMap(
                  controller: _mapController,
                  center: _startCenter,
                  zoom: _startZoom,
                  pin: _pin,
                  onTap: _dropPin,
                ),
                if (_results.isNotEmpty)
                  Positioned(
                    left: 8,
                    right: 8,
                    top: 8,
                    child: _SearchResults(results: _results, onChoose: _choose),
                  )
                else if (_pin == null)
                  const Positioned(
                    left: 0,
                    right: 0,
                    top: 12,
                    child: Center(child: _Hint('Search, or tap the map to drop a pin')),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                children: [
                  TextField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Place name',
                      hintText: 'e.g. Engineering Building, Room 204',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _canSave ? _save : null,
                      icon: const Icon(Icons.check),
                      label: const Text('Use this location'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The list of search matches shown over the map.
class _SearchResults extends StatelessWidget {
  const _SearchResults({required this.results, required this.onChoose});

  final List<PlaceResult> results;
  final ValueChanged<PlaceResult> onChoose;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 4,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 320),
        child: ListView(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          children: [
            for (final result in results)
              ListTile(
                leading: const Icon(Icons.place_outlined),
                title: Text(result.name),
                subtitle: Text(
                  result.address,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => onChoose(result),
              ),
          ],
        ),
      ),
    );
  }
}

/// A small rounded label floating over the map.
class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.inverseSurface.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(999),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Text(
          text,
          style: TextStyle(color: scheme.onInverseSurface),
        ),
      ),
    );
  }
}
