class Activity {
  final int id;
  final int tripId;
  final String name;
  final String activityDate; // 'YYYY-MM-DD'
  final String? startTime;    // 'HH:MM:SS' or null
  final String? endTime;
  final String? location;
  final String category;
  final String? notes;

  Activity({
    required this.id,
    required this.tripId,
    required this.name,
    required this.activityDate,
    this.startTime,
    this.endTime,
    this.location,
    required this.category,
    this.notes,
  });

  factory Activity.fromJson(Map<String, dynamic> json) {
    return Activity(
      id: json['id'],
      tripId: json['trip_id'],
      name: json['activity'],
      activityDate: json['activity_date'],
      startTime: json['start_time'],
      endTime: json['end_time'],
      location: json['location'],
      category: json['category'] ?? 'Activities',
      notes: json['notes'],
    );
  }
}