import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/geo/geo_point.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/square_back_button.dart';
import '../../../services/location_service.dart';
import '../../../services/osm_http.dart';
import '../../../services/place_search_service.dart';
import '../../auth/presentation/auth_form_helpers.dart';

/// Where the map opens when there is no pin and no location (Matara).
const _defaultCenter = LatLng(5.9485, 80.5353);

/// Pick an event location by searching or by tapping the map.
/// Pops with the chosen [Place].
class LocationPickerScreen extends ConsumerStatefulWidget {
  const LocationPickerScreen({super.key, this.initial});

  /// Place already set on the event, shown as the pin.
  final Place? initial;

  @override
  ConsumerState<LocationPickerScreen> createState() =>
      _LocationPickerScreenState();
}

class _LocationPickerScreenState extends ConsumerState<LocationPickerScreen> {
  final _map = MapController();
  final _query = TextEditingController();
  Place? _picked;
  List<Place> _results = const [];
  bool _searching = false;
  bool _naming = false;
  bool _locating = false;
  GeoPoint? _me;

  @override
  void initState() {
    super.initState();
    _picked = widget.initial;
    if (_picked == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goToMe(quiet: true));
    }
  }

  @override
  void dispose() {
    _query.dispose();
    _map.dispose();
    super.dispose();
  }

  LatLng _latLng(GeoPoint p) => LatLng(p.lat, p.lng);

  Future<void> _search() async {
    final q = _query.text.trim();
    if (q.isEmpty || _searching) return;
    FocusScope.of(context).unfocus();
    setState(() => _searching = true);
    try {
      final results = await ref
          .read(placeSearchServiceProvider)
          .search(q, near: _me ?? _picked?.point);
      if (!mounted) return;
      setState(() => _results = results);
      if (results.isEmpty) showAuthSnackBar(context, 'No places found.');
    } catch (_) {
      if (mounted) {
        showAuthSnackBar(context, "Couldn't search right now. Try again.");
      }
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _choose(Place place) {
    setState(() {
      _picked = place;
      _results = const [];
    });
    _map.move(_latLng(place.point), 16);
  }

  Future<void> _dropPin(LatLng at) async {
    final point = GeoPoint(at.latitude, at.longitude);
    setState(() {
      _results = const [];
      _picked = Place(name: 'Dropped pin', point: point);
      _naming = true;
    });
    try {
      final named = await ref.read(placeSearchServiceProvider).reverse(point);
      // Ignore the answer if the user moved the pin again meanwhile.
      if (mounted && named != null && _picked?.point == point) {
        setState(() => _picked = named);
      }
    } catch (_) {
      // Keep "Dropped pin"; the user can rename it on the form.
    } finally {
      if (mounted && _picked?.point == point) setState(() => _naming = false);
    }
  }

  Future<void> _goToMe({bool quiet = false}) async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final me = await ref.read(locationServiceProvider).current();
      if (!mounted) return;
      setState(() => _me = me);
      _map.move(_latLng(me), 15);
    } on LocationException catch (e) {
      if (mounted && !quiet) showAuthSnackBar(context, e.message);
    } catch (_) {
      if (mounted && !quiet) {
        showAuthSnackBar(context, "Couldn't find your location right now.");
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final picked = _picked;
    final me = _me;

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: picked != null
                  ? _latLng(picked.point)
                  : _defaultCenter,
              initialZoom: picked != null ? 16 : 13,
              onTap: (_, at) => _dropPin(at),
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: osmTilePackageName,
              ),
              MarkerLayer(
                markers: [
                  if (me != null)
                    Marker(
                      point: _latLng(me),
                      width: 22,
                      height: 22,
                      child: const _MyDot(),
                    ),
                  if (picked != null)
                    Marker(
                      point: _latLng(picked.point),
                      width: 48,
                      height: 48,
                      alignment: Alignment.topCenter,
                      child: const Icon(
                        Icons.location_on,
                        size: 48,
                        color: AppColors.danger,
                      ),
                    ),
                ],
              ),
              // Required by the OpenStreetMap tile usage policy.
              SafeArea(
                top: false,
                child: SimpleAttributionLayer.singleLink(
                  text: '© OpenStreetMap contributors',
                  alignment: Alignment.bottomLeft,
                ),
              ),
            ],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                children: [
                  Row(
                    children: [
                      const SquareBackButton(
                        color: AppColors.surface,
                        icon: Icons.arrow_back,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Material(
                          elevation: 2,
                          shape: const StadiumBorder(),
                          color: AppColors.surface,
                          child: TextField(
                            key: const Key('place_search'),
                            controller: _query,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) => _search(),
                            decoration: InputDecoration(
                              hintText: 'Search a place',
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 14,
                              ),
                              suffixIcon: _searching
                                  ? const Padding(
                                      padding: EdgeInsets.all(14),
                                      child: SizedBox.square(
                                        dimension: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    )
                                  : IconButton(
                                      tooltip: 'Search',
                                      icon: const Icon(Icons.search),
                                      onPressed: _search,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_results.isNotEmpty)
                    Flexible(
                      child: Card(
                        margin: const EdgeInsets.only(top: 8),
                        color: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          itemCount: _results.length,
                          separatorBuilder: (_, _) =>
                              const Divider(height: 1, indent: 56),
                          itemBuilder: (context, i) {
                            final place = _results[i];
                            return ListTile(
                              leading: const Icon(Icons.place_outlined),
                              title: Text(place.name),
                              subtitle: place.address == null
                                  ? null
                                  : Text(
                                      place.address!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                              onTap: () => _choose(place),
                            );
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'my_location',
        tooltip: 'Use my location',
        backgroundColor: AppColors.surface,
        onPressed: _goToMe,
        child: _locating
            ? const SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.my_location, color: AppColors.ink),
      ),
      bottomNavigationBar: picked == null
          ? null
          : Material(
              color: AppColors.surface,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _naming ? 'Finding the place name...' : picked.name,
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (picked.address != null && !_naming)
                        Text(
                          picked.address!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                          ),
                        ),
                      const SizedBox(height: 12),
                      FilledButton(
                        key: const Key('place_confirm'),
                        onPressed: _naming ? null : () => context.pop(picked),
                        child: const Text('Use this place'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

/// Blue dot for the phone's location.
class _MyDot extends StatelessWidget {
  const _MyDot();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.blue,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black26)],
      ),
    );
  }
}
