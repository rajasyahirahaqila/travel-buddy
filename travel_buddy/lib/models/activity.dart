import 'package:cloud_firestore/cloud_firestore.dart';

// trips/{tripId}/itinerary/{activityId}.
class Activity {
  final String id;
  final String name; // Firestore field "activity"
  final String activityDate; // Firestore field "date", 'YYYY-MM-DD'
  final String? startTime; // 'HH:mm'
  final String? endTime;
  final String? location;
  final String category;
  final String? notes;

  Activity({
    required this.id,
    required this.name,
    required this.activityDate,
    this.startTime,
    this.endTime,
    this.location,
    required this.category,
    this.notes,
  });

  static String? _optional(dynamic v) => v is String && v.isNotEmpty ? v : null;

  factory Activity.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Activity(
      id: doc.id,
      name: d['activity'] ?? '',
      activityDate: d['date'] ?? '',
      startTime: _optional(d['startTime']),
      endTime: _optional(d['endTime']),
      location: _optional(d['location']),
      category: d['category'] ?? 'Activities',
      notes: _optional(d['notes']),
    );
  }
}
