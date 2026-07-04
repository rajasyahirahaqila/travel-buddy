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
}