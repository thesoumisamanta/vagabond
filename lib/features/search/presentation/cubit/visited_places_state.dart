import 'package:vagabond/features/search/domain/entities/visited_place.dart';

class VisitedPlacesState {
  final List<VisitedPlace> places;
  final bool isLoading;
  final bool isSaving;
  final bool hasChanges;
  final String? error;
  final String? successMessage;

  const VisitedPlacesState({
    this.places = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.hasChanges = false,
    this.error,
    this.successMessage,
  });

  VisitedPlacesState copyWith({
    List<VisitedPlace>? places,
    bool? isLoading,
    bool? isSaving,
    bool? hasChanges,
    String? error,
    String? successMessage,
    bool clearError = false,
    bool clearSuccessMessage = false,
  }) {
    return VisitedPlacesState(
      places: places ?? this.places,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      hasChanges: hasChanges ?? this.hasChanges,
      error: clearError ? null : (error ?? this.error),
      successMessage: clearSuccessMessage ? null : (successMessage ?? this.successMessage),
    );
  }
}
