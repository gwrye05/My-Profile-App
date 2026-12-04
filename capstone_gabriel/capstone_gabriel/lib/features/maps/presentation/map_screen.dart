import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/config/config_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../events/domain/event_item.dart';
import '../../events/presentation/event_providers.dart';
import '../domain/map_location.dart';
import 'map_providers.dart';

class MapScreen extends ConsumerStatefulWidget {
  final bool pickMode; // true: returns the chosen MapLocation to the caller
  const MapScreen({super.key, this.pickMode = false});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _controller = MapController();
  final _query = TextEditingController();
  MapLocation? _selected;
  String? _message;
  bool _busy = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Color _pinColor(EventType t) {
    switch (t) {
      case EventType.appointment:
        return AppColors.appointment;
      case EventType.event:
        return AppColors.event;
      case EventType.deadline:
        return AppColors.deadline;
    }
  }

  void _select(MapLocation loc, {bool move = true}) {
    setState(() {
      _selected = loc;
      _message = null;
    });
    if (move) {
      _controller.move(LatLng(loc.latitude, loc.longitude),
          ref.read(appConfigProvider).defaultMapZoom);
    }
  }

  Future<void> _search() async {
    final q = _query.text.trim();
    if (q.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final hit = await ref.read(mapRepositoryProvider).search(q);
    if (!mounted) return;
    setState(() => _busy = false);
    if (hit == null) {
      setState(() => _message = 'No match found. Try a full street address, '
          'and check your internet connection.');
      return;
    }
    _select(hit);
  }

  Future<void> _useMyLocation() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final loc = await ref.read(mapRepositoryProvider).currentLocation();
      if (!mounted) return;
      _select(loc);
    } on LocationFailure catch (e) {
      if (mounted) setState(() => _message = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _dropPin(LatLng p) async {
    _select(
      MapLocation(
        label: 'Dropped pin',
        address:
            '${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)}',
        latitude: p.latitude,
        longitude: p.longitude,
      ),
      move: false,
    );
    final loc = await ref
        .read(mapRepositoryProvider)
        .describe(p.latitude, p.longitude);
    if (mounted && _selected?.latitude == p.latitude) {
      setState(() => _selected = loc);
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(appConfigProvider);
    final events = ref.watch(eventsProvider).valueOrNull ?? const <EventItem>[];
    final t = Theme.of(context).textTheme;

    final markers = <Marker>[
      for (final e in events)
        if (e.latitude != null && e.longitude != null)
          Marker(
            point: LatLng(e.latitude!, e.longitude!),
            width: 40,
            height: 40,
            alignment: Alignment.topCenter,
            child: Icon(Icons.location_on, size: 36, color: _pinColor(e.type)),
          ),
      if (_selected != null)
        Marker(
          point: LatLng(_selected!.latitude, _selected!.longitude),
          width: 44,
          height: 44,
          alignment: Alignment.topCenter,
          child: const Icon(Icons.place, size: 42, color: AppColors.primary),
        ),
    ];

    return AppScaffold(
      title: widget.pickMode ? 'Map a location' : 'Map',
      showBottomNav: false,
      actions: [
        if (widget.pickMode)
          IconButton(
            tooltip: 'Cancel',
            icon: const Icon(Icons.close),
            onPressed: () => context.pop(),
          ),
      ],
      body: Column(
        children: [
          const SizedBox(height: 12),
          TextField(
            controller: _query,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              labelText: 'Search campus or address',
              suffixIcon: IconButton(
                tooltip: 'Search',
                icon: const Icon(Icons.search),
                onPressed: _search,
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.pickMode
                      ? 'Search, or tap the map to drop a pin'
                      : 'Pins show your items that have a location',
                  style: t.bodySmall?.copyWith(color: AppColors.muted),
                ),
              ),
              TextButton.icon(
                onPressed: _busy ? null : _useMyLocation,
                icon: const Icon(Icons.my_location, size: 18),
                label: const Text('My location'),
              ),
            ],
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: FlutterMap(
                mapController: _controller,
                options: MapOptions(
                  initialCenter:
                      LatLng(config.defaultLatitude, config.defaultLongitude),
                  initialZoom: config.defaultMapZoom,
                  onTap: widget.pickMode ? (_, p) => _dropPin(p) : null,
                ),
                children: [
                  TileLayer(
                    urlTemplate: config.tileUrlTemplate,
                    userAgentPackageName: config.userAgentPackageName,
                  ),
                  MarkerLayer(markers: markers),
                  const SimpleAttributionWidget(
                    source: Text('© OpenStreetMap contributors'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_message!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          if (_selected != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_selected!.label,
                        style: t.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(_selected!.address,
                        style: t.bodyMedium?.copyWith(color: AppColors.muted)),
                  ],
                ),
              ),
            ),
          if (widget.pickMode) ...[
            const SizedBox(height: 10),
            FilledButton(
              onPressed:
                  _selected == null ? null : () => context.pop(_selected),
              child: const Text('Use this location'),
            ),
          ],
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}