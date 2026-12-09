import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vagabond/features/search/domain/entities/visited_place.dart';
import 'package:vagabond/features/search/domain/repositories/search_repository.dart';
import 'package:vagabond/features/search/presentation/cubit/visited_places_state.dart';

class VisitedPlacesCubit extends Cubit<VisitedPlacesState> {
  final SearchRepository searchRepository;

  VisitedPlacesCubit({required this.searchRepository}) : super(const VisitedPlacesState());

  Future<void> loadPlaces() async {
    emit(state.copyWith(isLoading: true, clearError: true, clearSuccessMessage: true));
    try {
      final places = await searchRepository.getMyVisitedPlaces();
      emit(state.copyWith(isLoading: false, places: places));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<bool> _mutate(
    Future<List<VisitedPlace>> Function() action, {
    required String successMessage,
  }) async {
    emit(state.copyWith(isSaving: true, clearError: true, clearSuccessMessage: true));
    try {
      final updated = await action();
      emit(
        state.copyWith(
          isSaving: false,
          places: updated,
          hasChanges: true,
          successMessage: successMessage,
        ),
      );
      return true;
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: e.toString().replaceAll('Exception: ', '')));
      return false;
    }
  }

  Future<bool> addPlace({
    required String name,
    required double latitude,
    required double longitude,
    required DateTime visitedAt,
    String notes = '',
  }) {
    return _mutate(
      () => searchRepository.addVisitedPlace(
        name: name,
        latitude: latitude,
        longitude: longitude,
        visitedAt: visitedAt,
        notes: notes,
      ),
      successMessage: 'Visited area added',
    );
  }

  Future<bool> updatePlace({
    required String placeId,
    required String name,
    required double latitude,
    required double longitude,
    required DateTime visitedAt,
    String notes = '',
  }) {
    return _mutate(
      () => searchRepository.updateVisitedPlace(
        placeId: placeId,
        name: name,
        latitude: latitude,
        longitude: longitude,
        visitedAt: visitedAt,
        notes: notes,
      ),
      successMessage: 'Visited area updated',
    );
  }

  Future<bool> deletePlace(String placeId) {
    return _mutate(
      () => searchRepository.deleteVisitedPlace(placeId: placeId),
      successMessage: 'Visited area removed',
    );
  }
}
