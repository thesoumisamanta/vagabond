import 'package:vagabond/features/search/domain/entities/visited_place.dart';

class VisitedPlaceModel extends VisitedPlace {
  const VisitedPlaceModel({
    required super.id,
    required super.name,
    required super.latitude,
    required super.longitude,
    required super.visitedAt,
    super.notes = '',
  });

  factory VisitedPlaceModel.fromJson(Map<String, dynamic> json) {
    final rawDate = json['visitedAt']?.toString();
    final parsedDate = rawDate != null ? DateTime.tryParse(rawDate)?.toLocal() : null;
    return VisitedPlaceModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      visitedAt: parsedDate ?? DateTime.now(),
      notes: (json['notes'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'visitedAt': visitedAt.toUtc().toIso8601String(),
      'notes': notes,
    };
  }

  static List<VisitedPlaceModel> parseAndSortList(dynamic rawList) {
    if (rawList is! List) return const [];
    final items = rawList
        .whereType<Map<String, dynamic>>()
        .map(VisitedPlaceModel.fromJson)
        .toList();
    items.sort((a, b) => a.visitedAt.compareTo(b.visitedAt));
    return items;
  }
}
