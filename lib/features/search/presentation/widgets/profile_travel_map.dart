import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:vagabond/core/constants/app_strings.dart';
import 'package:vagabond/features/search/domain/entities/visited_place.dart';

class ProfileTravelMap extends StatefulWidget {
  final List<VisitedPlace> places;
  final bool isSelf;
  final VoidCallback? onManageTap;

  const ProfileTravelMap({
    super.key,
    required this.places,
    required this.isSelf,
    this.onManageTap,
  });

  static List<VisitedPlace> sortChronologically(List<VisitedPlace> places) {
    final sorted = [...places];
    sorted.sort((a, b) => a.visitedAt.compareTo(b.visitedAt));
    return sorted;
  }

  static List<LatLng> routePoints(List<VisitedPlace> sortedPlaces) {
    return sortedPlaces.map((p) => LatLng(p.latitude, p.longitude)).toList();
  }

  static CameraFit? computeInitialCameraFit(List<LatLng> points) {
    if (points.isEmpty) return null;
    if (points.length == 1) {
      final p = points.first;
      return CameraFit.bounds(
        bounds: LatLngBounds(
          LatLng((p.latitude - 0.04).clamp(-85.0, 85.0), (p.longitude - 0.04).clamp(-180.0, 180.0)),
          LatLng((p.latitude + 0.04).clamp(-85.0, 85.0), (p.longitude + 0.04).clamp(-180.0, 180.0)),
        ),
        padding: const EdgeInsets.all(36),
        maxZoom: 11.5,
      );
    }
    return CameraFit.bounds(
      bounds: LatLngBounds.fromPoints(points),
      padding: const EdgeInsets.all(42),
      maxZoom: 12.5,
    );
  }

  @override
  State<ProfileTravelMap> createState() => _ProfileTravelMapState();
}

class _ProfileTravelMapState extends State<ProfileTravelMap> {
  final MapController _mapController = MapController();
  String? _selectedPlaceId;

  @override
  void didUpdateWidget(covariant ProfileTravelMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.places != widget.places && widget.places.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fitAll();
      });
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _fitAll() {
    final sorted = ProfileTravelMap.sortChronologically(widget.places);
    final points = ProfileTravelMap.routePoints(sorted);
    final fit = ProfileTravelMap.computeInitialCameraFit(points);
    if (fit == null) return;
    try {
      if (points.length == 1) {
        _mapController.move(points.first, 11.5);
      } else {
        _mapController.fitCamera(fit);
      }
      setState(() => _selectedPlaceId = null);
    } catch (_) {}
  }

  void _focusPlace(VisitedPlace place) {
    try {
      _mapController.move(LatLng(place.latitude, place.longitude), 10.5);
    } catch (_) {}
    setState(() => _selectedPlaceId = place.id);
  }

  String _formatDate(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final local = date.toLocal();
    return '${months[local.month - 1]} ${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    final sortedPlaces = ProfileTravelMap.sortChronologically(widget.places);
    final points = ProfileTravelMap.routePoints(sortedPlaces);

    if (sortedPlaces.isEmpty) {
      if (!widget.isSelf) {
        return const SizedBox.shrink();
      }
      return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.04),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3B82F6).withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.explore_outlined, color: Color(0xFF60A5FA), size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        AppStrings.profileTravelJourneyTitle,
                        style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        AppStrings.profileTravelEmptyOwn,
                        style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                if (widget.onManageTap != null)
                  TextButton(
                    onPressed: widget.onManageTap,
                    child: const Text(
                      'Add',
                      style: TextStyle(color: Color(0xFF818CF8), fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    final initialFit = ProfileTravelMap.computeInitialCameraFit(points);

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.04),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
                child: Row(
                  children: [
                    const Icon(Icons.route_rounded, color: Color(0xFF3B82F6), size: 18),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        AppStrings.profileTravelJourneyTitle,
                        style: TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                    GestureDetector(
                      onTap: _fitAll,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white.withOpacity(0.12)),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.fit_screen_outlined, color: Color(0xFF818CF8), size: 13),
                            SizedBox(width: 4),
                            Text(
                              AppStrings.profileTravelFitAll,
                              style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (widget.isSelf && widget.onManageTap != null) ...[
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: widget.onManageTap,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF6366F1).withOpacity(0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.add_location_alt_outlined, color: Color(0xFF818CF8), size: 16),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Smooth Interactive Map bounded to visited places
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    height: 220,
                    width: double.infinity,
                    child: FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: points.first,
                        initialZoom: 5.0,
                        initialCameraFit: points.length > 1 ? initialFit : null,
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                        ),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
                          subdomains: const ['a', 'b', 'c', 'd'],
                          userAgentPackageName: 'app.vagabond.com',
                        ),
                        if (points.length >= 2)
                          PolylineLayer(
                            polylines: [
                              Polyline(
                                points: points,
                                strokeWidth: 4.0,
                                color: const Color(0xFF3B82F6),
                                borderStrokeWidth: 2.0,
                                borderColor: Colors.white.withOpacity(0.9),
                              ),
                            ],
                          ),
                        MarkerLayer(
                          markers: [
                            for (var i = 0; i < sortedPlaces.length; i++)
                              _buildPlaceMarker(sortedPlaces[i], i + 1),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Chronological Stops Chips
              SizedBox(
                height: 54,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  itemCount: sortedPlaces.length,
                  separatorBuilder: (_, _) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(Icons.arrow_forward_rounded, color: const Color(0xFF3B82F6).withOpacity(0.8), size: 14),
                  ),
                  itemBuilder: (context, index) {
                    final place = sortedPlaces[index];
                    final isSelected = _selectedPlaceId == place.id;
                    return GestureDetector(
                      onTap: () => _focusPlace(place),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF3B82F6).withOpacity(0.28)
                              : Colors.white.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected ? const Color(0xFF3B82F6) : Colors.white.withOpacity(0.12),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 18,
                              height: 18,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: Color(0xFF3B82F6),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '${index + 1}',
                                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${place.name} · ${_formatDate(place.visitedAt)}',
                              style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Marker _buildPlaceMarker(VisitedPlace place, int orderNumber) {
    final isSelected = _selectedPlaceId == place.id;
    return Marker(
      point: LatLng(place.latitude, place.longitude),
      width: 120,
      height: 54,
      alignment: Alignment.topCenter,
      child: GestureDetector(
        onTap: () => _focusPlace(place),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A).withOpacity(0.88),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isSelected ? const Color(0xFF3B82F6) : Colors.white.withOpacity(0.25),
                ),
              ),
              child: Text(
                '$orderNumber. ${place.name}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w600),
              ),
            ),
            Icon(
              Icons.location_on_rounded,
              color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFEF4444),
              size: isSelected ? 32 : 28,
              shadows: const [Shadow(color: Colors.black38, blurRadius: 4, offset: Offset(0, 2))],
            ),
          ],
        ),
      ),
    );
  }
}
