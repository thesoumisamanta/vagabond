class VisitedPlace {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final DateTime visitedAt;
  final String notes;

  const VisitedPlace({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.visitedAt,
    this.notes = '',
  });
}
