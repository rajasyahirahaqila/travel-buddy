import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/activity.dart';
import 'api_config.dart';

class ItineraryService {
  static final String baseUrl = '${ApiConfig.baseUrl}/itineraries';

  // GET /api/itineraries?trip_id=X — activities for one trip,
  // already ordered by date then time from the backend.
  static Future<List<Activity>> getActivities(int tripId) async {
    final response = await http.get(
      Uri.parse('$baseUrl?trip_id=$tripId'),
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((item) => Activity.fromJson(item)).toList();
    }

    throw Exception('Failed to load activities: ${response.body}');
  }

  // POST /api/itineraries — create a new activity.
  static Future<void> addActivity({
    required int tripId,
    required int createdBy,
    required String activity,
    required String activityDate,
    String? startTime,
    String? endTime,
    String? location,
    required String category,
    String? notes,
  }) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'trip_id': tripId,
        'created_by': createdBy,
        'activity': activity,
        'activity_date': activityDate,
        'start_time': startTime,
        'end_time': endTime,
        'location': location,
        'category': category,
        'notes': notes,
      }),
    );

    if (response.statusCode != 201) {
      throw Exception('Failed to add activity: ${response.body}');
    }
  }

  // PUT /api/itineraries/{id} — edit an existing activity.
  static Future<void> updateActivity({
    required int id,
    required String activity,
    required String activityDate,
    String? startTime,
    String? endTime,
    String? location,
    required String category,
    String? notes,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'activity': activity,
        'activity_date': activityDate,
        'start_time': startTime,
        'end_time': endTime,
        'location': location,
        'category': category,
        'notes': notes,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to update activity: ${response.body}');
    }
  }

  // DELETE /api/itineraries/{id} — remove an activity.
  static Future<void> deleteActivity(int id) async {
    final response = await http.delete(Uri.parse('$baseUrl/$id'));

    if (response.statusCode != 200) {
      throw Exception('Failed to delete activity: ${response.body}');
    }
  }
}