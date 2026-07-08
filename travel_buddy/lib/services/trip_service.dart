import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/trip.dart';
import 'api_config.dart';

class TripService {
  // Builds on the shared base URL from ApiConfig, adding the /trips path.
  static final String baseUrl = '${ApiConfig.baseUrl}/trips';

  // GET /api/trips — returns all trips as a list of Trip objects.
  static Future<List<Trip>> getTrips() async {
    final response = await http.get(Uri.parse(baseUrl));

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((item) => Trip.fromJson(item)).toList();
    }

    throw Exception('Failed to load trips: ${response.body}');
  }

  // GET /api/trips/{id} — returns a single trip.
  static Future<Trip> getTrip(int id) async {
    final response = await http.get(Uri.parse('$baseUrl/$id'));

    if (response.statusCode == 200) {
      return Trip.fromJson(jsonDecode(response.body));
    }

    throw Exception('Failed to load trip: ${response.body}');
  }

  // POST /api/trips — create a new trip.
  static Future<void> createTrip({
    required int creatorId,
    required String tripName,
    required String destination,
    required String startDate,
    required String endDate,
    required double budget,
    String? description,
    required String cover,
  }) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'creator_id': creatorId,
        'trip_name': tripName,
        'destination': destination,
        'start_date': startDate,
        'end_date': endDate,
        'budget': budget,
        'description': description,
        'cover': cover,
      }),
    );

    if (response.statusCode != 201) {
      throw Exception('Failed to create trip: ${response.body}');
    }
  }

  // PUT /api/trips/{id} — update an existing trip.
  static Future<void> updateTrip({
    required int id,
    required String tripName,
    required String destination,
    required String startDate,
    required String endDate,
    required double budget,
    String? description,
    required String cover,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'trip_name': tripName,
        'destination': destination,
        'start_date': startDate,
        'end_date': endDate,
        'budget': budget,
        'description': description,
        'cover': cover,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to update trip: ${response.body}');
    }
  }

  // DELETE /api/trips/{id} — remove a trip (cascades to its expenses,
  // members, itinerary, and invitations on the backend).
  static Future<void> deleteTrip(int id) async {
    final response = await http.delete(Uri.parse('$baseUrl/$id'));

    if (response.statusCode != 200) {
      throw Exception('Failed to delete trip: ${response.body}');
    }
  }
}
