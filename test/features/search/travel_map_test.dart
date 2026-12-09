import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:vagabond/core/constants/app_strings.dart';
import 'package:vagabond/core/network/api_client.dart';
import 'package:vagabond/core/services/storage_service.dart';
import 'package:vagabond/features/post/domain/entities/post.dart';
import 'package:vagabond/features/search/data/datasources/place_geocoding_service.dart';
import 'package:vagabond/features/search/data/datasources/search_remote_datasource.dart';
import 'package:vagabond/features/search/data/models/user_profile_model.dart';
import 'package:vagabond/features/search/data/models/visited_place_model.dart';
import 'package:vagabond/features/search/data/repositories/search_repository_impl.dart';
import 'package:vagabond/features/search/domain/entities/search_user.dart';
import 'package:vagabond/features/search/domain/entities/user_profile.dart';
import 'package:vagabond/features/search/domain/entities/visited_place.dart';
import 'package:vagabond/features/search/domain/repositories/search_repository.dart';
import 'package:vagabond/features/search/presentation/cubit/visited_places_cubit.dart';
import 'package:vagabond/features/search/presentation/screens/visited_places_screen.dart';
import 'package:vagabond/features/search/presentation/widgets/profile_travel_map.dart';

class _FakeStorageService extends StorageService {
  _FakeStorageService() : super(secureStorage: const FlutterSecureStorage());

  @override
  Future<String?> getAccessToken() async => 'jwt-token';
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      _handler(options);

  @override
  void close({bool force = false}) {}
}

class _FakeSearchRepository implements SearchRepository {
  final List<VisitedPlace> _places;

  _FakeSearchRepository(this._places);

  @override
  Future<List<VisitedPlace>> getMyVisitedPlaces() async => _places;

  @override
  Future<List<VisitedPlace>> addVisitedPlace({
    required String name,
    required double latitude,
    required double longitude,
    required DateTime visitedAt,
    String notes = '',
  }) async =>
      _places;

  @override
  Future<List<VisitedPlace>> updateVisitedPlace({
    required String placeId,
    required String name,
    required double latitude,
    required double longitude,
    required DateTime visitedAt,
    String notes = '',
  }) async =>
      _places;

  @override
  Future<List<VisitedPlace>> deleteVisitedPlace({required String placeId}) async => _places;

  @override
  Future<List<SearchUser>> searchUsers({required String query}) async => const [];

  @override
  Future<UserProfile> getUserProfile({required String id}) async => throw UnimplementedError();

  @override
  Future<bool> toggleFollowUser({required String id}) async => false;

  @override
  Future<List<SearchUser>> getFollowers({required String id}) async => const [];

  @override
  Future<List<SearchUser>> getFollowing({required String id}) async => const [];

  @override
  Future<FeedResponse> getUserPosts({required String userId, int page = 1, int limit = 12}) async =>
      throw UnimplementedError();
}

void main() {
  final pelling = VisitedPlace(
    id: 'vp-1',
    name: 'Pelling, Sikkim',
    latitude: 27.3198,
    longitude: 88.2400,
    visitedAt: DateTime(2022, 4, 15),
  );
  final puri = VisitedPlace(
    id: 'vp-2',
    name: 'Puri, Odisha',
    latitude: 19.8135,
    longitude: 85.8312,
    visitedAt: DateTime(2023, 2, 10),
  );
  final spiti = VisitedPlace(
    id: 'vp-3',
    name: 'Spiti Valley',
    latitude: 32.2461,
    longitude: 78.0349,
    visitedAt: DateTime(2024, 6, 20),
  );

  group('VisitedPlace chronological sorting & map bounds', () {
    test('VisitedPlaceModel.parseAndSortList orders trips chronologically by visitedAt', () {
      final sorted = VisitedPlaceModel.parseAndSortList([
        {
          '_id': 'vp-3',
          'name': 'Spiti Valley',
          'latitude': 32.2461,
          'longitude': 78.0349,
          'visitedAt': '2024-06-20T00:00:00Z',
        },
        {
          '_id': 'vp-1',
          'name': 'Pelling, Sikkim',
          'latitude': 27.3198,
          'longitude': 88.2400,
          'visitedAt': '2022-04-15T00:00:00Z',
        },
        {
          '_id': 'vp-2',
          'name': 'Puri, Odisha',
          'latitude': 19.8135,
          'longitude': 85.8312,
          'visitedAt': '2023-02-10T00:00:00Z',
        },
      ]);

      expect(sorted.map((p) => p.name).toList(), ['Pelling, Sikkim', 'Puri, Odisha', 'Spiti Valley']);
    });

    test('UserProfileModel parses visitedPlaces chronologically', () {
      final profile = UserProfileModel.fromJson({
        'success': true,
        'data': {
          'user': {
            '_id': 'u1',
            'username': 'elena.roams',
            'email': 'e@example.com',
            'fullName': 'Elena Vance',
            'accountType': 'personal',
            'bio': '',
            'profilePicture': {'url': ''},
            'coverPhoto': {'url': ''},
            'location': '',
            'website': '',
            'followersCount': 0,
            'followingCount': 0,
            'postsCount': 0,
            'isVerified': false,
            'isEmailVerified': true,
            'isPrivate': false,
            'createdAt': '2026-12-01T00:00:00Z',
          },
          'isFollowing': false,
          'visitedPlaces': [
            {
              '_id': 'vp-2',
              'name': 'Puri, Odisha',
              'latitude': 19.8135,
              'longitude': 85.8312,
              'visitedAt': '2023-02-10T00:00:00Z',
            },
            {
              '_id': 'vp-1',
              'name': 'Pelling, Sikkim',
              'latitude': 27.3198,
              'longitude': 88.2400,
              'visitedAt': '2022-04-15T00:00:00Z',
            },
          ],
        },
      });

      expect(profile.visitedPlaces.length, 2);
      expect(profile.visitedPlaces.first.name, 'Pelling, Sikkim');
      expect(profile.visitedPlaces.last.name, 'Puri, Odisha');
    });

    test('ProfileTravelMap.computeInitialCameraFit fits city-only vs intercontinental bounds accurately', () {
      final kolkataFit = ProfileTravelMap.computeInitialCameraFit(const [
        LatLng(22.5726, 88.3639),
        LatLng(22.5513, 88.3527),
      ]) as FitBounds;
      expect(kolkataFit.bounds.north - kolkataFit.bounds.south, lessThan(0.1));

      final indiaToAmericaFit = ProfileTravelMap.computeInitialCameraFit(const [
        LatLng(22.5726, 88.3639),
        LatLng(40.7128, -74.0060),
      ]) as FitBounds;
      expect(indiaToAmericaFit.bounds.east - indiaToAmericaFit.bounds.west, greaterThan(150.0));
    });
  });

  group('VisitedPlacesCubit & RemoteDataSource', () {
    late Dio dio;
    late VisitedPlacesCubit cubit;

    setUp(() {
      dio = Dio(BaseOptions(baseUrl: 'https://example.com/api/v1/'));
      final apiClient = ApiClient(dio: dio, storageService: _FakeStorageService());
      final ds = SearchRemoteDataSourceImpl(apiClient: apiClient);
      final repo = SearchRepositoryImpl(remoteDataSource: ds);
      cubit = VisitedPlacesCubit(searchRepository: repo);
    });

    tearDown(() async {
      await cubit.close();
    });

    test('loads, adds, and deletes visited places cleanly', () async {
      dio.httpClientAdapter = _StubAdapter((options) async {
        if (options.method == 'GET' && options.path == 'users/visited-places') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'data': {
                'visitedPlaces': [
                  {
                    '_id': 'vp-1',
                    'name': 'Pelling, Sikkim',
                    'latitude': 27.3198,
                    'longitude': 88.24,
                    'visitedAt': '2022-04-15T00:00:00Z',
                  },
                ],
              },
            }),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        if (options.method == 'POST' && options.path == 'users/visited-places') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'data': {
                'visitedPlaces': [
                  {
                    '_id': 'vp-1',
                    'name': 'Pelling, Sikkim',
                    'latitude': 27.3198,
                    'longitude': 88.24,
                    'visitedAt': '2022-04-15T00:00:00Z',
                  },
                  {
                    '_id': 'vp-2',
                    'name': 'Puri, Odisha',
                    'latitude': 19.8135,
                    'longitude': 85.8312,
                    'visitedAt': '2023-02-10T00:00:00Z',
                  },
                ],
              },
            }),
            201,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'data': {
              'visitedPlaces': [
                {
                  '_id': 'vp-2',
                  'name': 'Puri, Odisha',
                  'latitude': 19.8135,
                  'longitude': 85.8312,
                  'visitedAt': '2023-02-10T00:00:00Z',
                },
              ],
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      await cubit.loadPlaces();
      expect(cubit.state.places.length, 1);

      final added = await cubit.addPlace(
        name: 'Puri, Odisha',
        latitude: 19.8135,
        longitude: 85.8312,
        visitedAt: DateTime(2023, 2, 10),
      );
      expect(added, isTrue);
      expect(cubit.state.places.length, 2);
      expect(cubit.state.hasChanges, isTrue);

      final removed = await cubit.deletePlace('vp-1');
      expect(removed, isTrue);
      expect(cubit.state.places.length, 1);
      expect(cubit.state.places.first.id, 'vp-2');
    });
  });

  group('Travel Map & VisitedPlacesScreen widgets', () {
    testWidgets('ProfileTravelMap renders FlutterMap, blue route polyline, and sequential locator pins',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            backgroundColor: const Color(0xFF0F172A),
            body: SingleChildScrollView(
              child: ProfileTravelMap(
                places: [spiti, pelling, puri], // Out-of-order input verifies chronological sorting
                isSelf: true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(FlutterMap), findsOneWidget);
      expect(find.byType(PolylineLayer), findsOneWidget);
      expect(find.byIcon(Icons.location_on_rounded), findsNWidgets(3));
      expect(find.text('1. Pelling, Sikkim'), findsOneWidget);
      expect(find.text('2. Puri, Odisha'), findsOneWidget);
      expect(find.text('3. Spiti Valley'), findsOneWidget);

      final tileLayer = tester.widget<TileLayer>(find.byType(TileLayer));
      expect(tileLayer.urlTemplate, contains('rastertiles/voyager'));

      final polylineLayer = tester.widget<PolylineLayer>(find.byType(PolylineLayer));
      expect(polylineLayer.polylines.first.color, const Color(0xFF3B82F6));
      expect(polylineLayer.polylines.first.points, [
        LatLng(pelling.latitude, pelling.longitude),
        LatLng(puri.latitude, puri.longitude),
        LatLng(spiti.latitude, spiti.longitude),
      ]);
    });

    testWidgets('VisitedPlacesScreen lists chronological places and add button', (tester) async {
      final cubit = VisitedPlacesCubit(
        searchRepository: _FakeSearchRepository([pelling, puri]),
      );
      addTearDown(cubit.close);

      await tester.pumpWidget(
        BlocProvider<VisitedPlacesCubit>.value(
          value: cubit,
          child: MaterialApp(
            home: VisitedPlacesScreen(geocodingService: PlaceGeocodingService(dio: Dio())),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Pelling, Sikkim'), findsOneWidget);
      expect(find.text('Puri, Odisha'), findsOneWidget);
      expect(find.text(AppStrings.visitingAreasAddButton), findsOneWidget);
    });
  });
}
