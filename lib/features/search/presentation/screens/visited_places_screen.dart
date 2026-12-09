import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:vagabond/core/constants/app_strings.dart';
import 'package:vagabond/core/di/injection_container.dart';
import 'package:vagabond/core/widgets/custom_button.dart';
import 'package:vagabond/core/widgets/custom_snackbar.dart';
import 'package:vagabond/core/widgets/custom_text_form_field.dart';
import 'package:vagabond/core/widgets/glass_card.dart';
import 'package:vagabond/features/search/data/datasources/place_geocoding_service.dart';
import 'package:vagabond/features/search/domain/entities/visited_place.dart';
import 'package:vagabond/features/search/presentation/cubit/visited_places_cubit.dart';
import 'package:vagabond/features/search/presentation/cubit/visited_places_state.dart';

class VisitedPlacesScreen extends StatefulWidget {
  final PlaceGeocodingService? geocodingService;

  const VisitedPlacesScreen({super.key, this.geocodingService});

  @override
  State<VisitedPlacesScreen> createState() => _VisitedPlacesScreenState();
}

class _VisitedPlacesScreenState extends State<VisitedPlacesScreen> {
  late final PlaceGeocodingService _geocodingService;

  @override
  void initState() {
    super.initState();
    _geocodingService = widget.geocodingService ?? sl<PlaceGeocodingService>();
    context.read<VisitedPlacesCubit>().loadPlaces();
  }

  void _popWithResult(bool hasChanges) {
    if (GoRouter.maybeOf(context) != null) {
      context.pop(hasChanges);
    } else {
      Navigator.of(context).maybePop(hasChanges);
    }
  }

  Future<void> _openPlaceEditor({VisitedPlace? existing}) async {
    final cubit = context.read<VisitedPlacesCubit>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BlocProvider<VisitedPlacesCubit>.value(
        value: cubit,
        child: _VisitedPlaceEditorSheet(
          geocodingService: _geocodingService,
          existing: existing,
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final local = dt.toLocal();
    return '${local.day.toString().padLeft(2, '0')} ${months[local.month - 1]} ${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<VisitedPlacesCubit, VisitedPlacesState>(
      listener: (context, state) {
        if (state.error != null) {
          CustomSnackBar.showError(context, state.error!);
        } else if (state.successMessage != null) {
          CustomSnackBar.showSuccess(context, state.successMessage!);
        }
      },
      builder: (context, state) {
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              _popWithResult(state.hasChanges);
            }
          },
          child: Scaffold(
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => _popWithResult(state.hasChanges),
              ),
              title: const Text(
                AppStrings.visitingAreasTitle,
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.add_location_alt_outlined, color: Color(0xFF818CF8)),
                  onPressed: state.isSaving ? null : () => _openPlaceEditor(),
                ),
              ],
            ),
            extendBodyBehindAppBar: true,
            body: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0F172A), Color(0xFF1E1B4B), Color(0xFF0F172A)],
                ),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    Expanded(
                      child: state.isLoading
                          ? const Center(
                              child: CircularProgressIndicator(
                                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6366F1)),
                              ),
                            )
                          : state.places.isEmpty
                              ? _buildEmptyState()
                              : ListView.builder(
                                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                                  itemCount: state.places.length,
                                  itemBuilder: (context, index) {
                                    final place = state.places[index];
                                    final isLast = index == state.places.length - 1;
                                    return _buildTimelineItem(place, index + 1, isLast, state.isSaving);
                                  },
                                ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                      child: SizedBox(
                        width: double.infinity,
                        child: CustomButton(
                          text: AppStrings.visitingAreasAddButton,
                          onPressed: state.isSaving ? null : () => _openPlaceEditor(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: GlassCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withOpacity(0.16),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.map_outlined, color: Color(0xFF60A5FA), size: 32),
              ),
              const SizedBox(height: 16),
              const Text(
                AppStrings.visitingAreasEmptyTitle,
                style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                AppStrings.visitingAreasEmptySubtitle,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withOpacity(0.65), fontSize: 13.5, height: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimelineItem(VisitedPlace place, int step, bool isLast, bool isSaving) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Column(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: Color(0xFF3B82F6), shape: BoxShape.circle),
                  child: Text(
                    '$step',
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: const Color(0xFF3B82F6).withOpacity(0.5),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                borderRadius: 16,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            place.name,
                            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.calendar_today_outlined, color: Color(0xFF818CF8), size: 12),
                              const SizedBox(width: 5),
                              Text(
                                _formatDate(place.visitedAt),
                                style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '${place.latitude.toStringAsFixed(2)}, ${place.longitude.toStringAsFixed(2)}',
                                style: TextStyle(color: Colors.white.withOpacity(0.45), fontSize: 11),
                              ),
                            ],
                          ),
                          if (place.notes.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              place.notes,
                              style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12.5),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, color: Color(0xFF818CF8), size: 19),
                      onPressed: isSaving ? null : () => _openPlaceEditor(existing: place),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 19),
                      onPressed: isSaving
                          ? null
                          : () => context.read<VisitedPlacesCubit>().deletePlace(place.id),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VisitedPlaceEditorSheet extends StatefulWidget {
  final PlaceGeocodingService geocodingService;
  final VisitedPlace? existing;

  const _VisitedPlaceEditorSheet({
    required this.geocodingService,
    this.existing,
  });

  @override
  State<_VisitedPlaceEditorSheet> createState() => _VisitedPlaceEditorSheetState();
}

class _VisitedPlaceEditorSheetState extends State<_VisitedPlaceEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  final _searchController = TextEditingController();
  late final TextEditingController _nameController;
  late final TextEditingController _notesController;
  final MapController _pickerMapController = MapController();

  Timer? _debounce;
  List<PlaceSuggestion> _suggestions = const [];
  bool _isSearching = false;
  late LatLng _selectedLatLng;
  late DateTime _visitedAt;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _notesController = TextEditingController(text: widget.existing?.notes ?? '');
    _selectedLatLng = widget.existing != null
        ? LatLng(widget.existing!.latitude, widget.existing!.longitude)
        : const LatLng(22.5726, 88.3639);
    _visitedAt = widget.existing?.visitedAt ?? DateTime.now();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _nameController.dispose();
    _notesController.dispose();
    _pickerMapController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    if (query.trim().length < 2) {
      setState(() {
        _suggestions = const [];
        _isSearching = false;
      });
      return;
    }
    setState(() => _isSearching = true);
    _debounce = Timer(const Duration(milliseconds: 450), () async {
      final results = await widget.geocodingService.searchPlaces(query);
      if (!mounted) return;
      setState(() {
        _suggestions = results;
        _isSearching = false;
      });
    });
  }

  void _applySuggestion(PlaceSuggestion suggestion) {
    final point = LatLng(suggestion.latitude, suggestion.longitude);
    setState(() {
      _selectedLatLng = point;
      _nameController.text = suggestion.shortName;
      _suggestions = const [];
      _searchController.clear();
    });
    try {
      _pickerMapController.move(point, 11.0);
    } catch (_) {}
  }

  Future<void> _onMapTap(TapPosition tapPosition, LatLng point) async {
    setState(() => _selectedLatLng = point);
    if (_nameController.text.trim().isEmpty) {
      final resolved = await widget.geocodingService.reverseGeocode(point.latitude, point.longitude);
      if (mounted && resolved != null && resolved.isNotEmpty && _nameController.text.trim().isEmpty) {
        setState(() => _nameController.text = resolved);
      }
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _visitedAt,
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      setState(() => _visitedAt = picked);
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final cubit = context.read<VisitedPlacesCubit>();
    final ok = widget.existing == null
        ? await cubit.addPlace(
            name: _nameController.text.trim(),
            latitude: _selectedLatLng.latitude,
            longitude: _selectedLatLng.longitude,
            visitedAt: _visitedAt,
            notes: _notesController.text.trim(),
          )
        : await cubit.updatePlace(
            placeId: widget.existing!.id,
            name: _nameController.text.trim(),
            latitude: _selectedLatLng.latitude,
            longitude: _selectedLatLng.longitude,
            visitedAt: _visitedAt,
            notes: _notesController.text.trim(),
          );
    if (ok && mounted) {
      Navigator.of(context).pop();
    }
  }

  String _formatFullDate(DateTime dt) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final local = dt.toLocal();
    return '${local.day.toString().padLeft(2, '0')} ${months[local.month - 1]} ${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isSaving = context.watch<VisitedPlacesCubit>().state.isSaving;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.existing == null ? AppStrings.visitingAreasAddTitle : AppStrings.visitingAreasEditTitle,
                style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              CustomTextFormField(
                controller: _searchController,
                labelText: 'Search Location',
                hintText: AppStrings.visitingAreasSearchHint,
                enabled: !isSaving,
                onChanged: _onSearchChanged,
                prefixIcon: const Icon(Icons.search, color: Color(0xFF818CF8)),
                suffixIcon: _isSearching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null,
              ),
              if (_suggestions.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  constraints: const BoxConstraints(maxHeight: 160),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1B4B),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(0.12)),
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _suggestions.length,
                    separatorBuilder: (_, _) => Divider(height: 1, color: Colors.white.withOpacity(0.08)),
                    itemBuilder: (context, idx) {
                      final s = _suggestions[idx];
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.location_on_outlined, color: Color(0xFF3B82F6), size: 18),
                        title: Text(
                          s.shortName,
                          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          s.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 11),
                        ),
                        onTap: () => _applySuggestion(s),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 180,
                  child: FlutterMap(
                    mapController: _pickerMapController,
                    options: MapOptions(
                      initialCenter: _selectedLatLng,
                      initialZoom: 5.5,
                      onTap: _onMapTap,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
                        subdomains: const ['a', 'b', 'c', 'd'],
                        userAgentPackageName: 'app.vagabond.com',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _selectedLatLng,
                            width: 40,
                            height: 40,
                            alignment: Alignment.topCenter,
                            child: const Icon(Icons.location_on_rounded, color: Color(0xFF3B82F6), size: 36),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${AppStrings.visitingAreasTapMapHint} (${_selectedLatLng.latitude.toStringAsFixed(3)}, ${_selectedLatLng.longitude.toStringAsFixed(3)})',
                style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 11),
              ),
              const SizedBox(height: 12),
              CustomTextFormField(
                controller: _nameController,
                labelText: AppStrings.visitingAreasPlaceNameLabel,
                hintText: AppStrings.visitingAreasPlaceNameHint,
                enabled: !isSaving,
                prefixIcon: const Icon(Icons.place_outlined, color: Color(0xFF818CF8)),
                validator: (val) => (val == null || val.trim().isEmpty) ? 'Please enter a place name' : null,
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: isSaving ? null : _pickDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.03),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined, color: Color(0xFF818CF8), size: 18),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${AppStrings.visitingAreasDateLabel}: ${_formatFullDate(_visitedAt)}',
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                        ),
                      ),
                      Icon(Icons.edit_calendar_outlined, color: Colors.white.withOpacity(0.6), size: 18),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              CustomTextFormField(
                controller: _notesController,
                labelText: AppStrings.visitingAreasNotesLabel,
                hintText: AppStrings.visitingAreasNotesHint,
                enabled: !isSaving,
                minLines: 1,
                maxLines: 3,
                prefixIcon: const Icon(Icons.notes_outlined, color: Color(0xFF818CF8)),
              ),
              const SizedBox(height: 18),
              CustomButton(
                text: AppStrings.visitingAreasSaveButton,
                isLoading: isSaving,
                onPressed: isSaving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
