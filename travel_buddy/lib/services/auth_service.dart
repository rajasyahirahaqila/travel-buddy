import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import 'api_config.dart';

class AuthService {
  static final String baseUrl = ApiConfig.baseUrl;

  // Registers a new account, saves the login token, returns the user.
  static Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
        'phone': phone,
      }),
    );

    if (response.statusCode == 201) {
      final data = jsonDecode(response.body);
      await _saveToken(data['token']);
      return AppUser.fromJson(data['user']);
    }

    throw Exception(_extractError(response.body));
  }

  // Logs in, saves the login token, returns the user.
  static Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      await _saveToken(data['token']);
      return AppUser.fromJson(data['user']);
    }

    throw Exception(_extractError(response.body));
  }

  // Logs out: tells the server to forget the token, and clears it locally.
  static Future<void> logout() async {
    final token = await getToken();
    if (token != null) {
      await http.post(
        Uri.parse('$baseUrl/logout'),
        headers: {'Authorization': 'Bearer $token'},
      );
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  // Fetches the currently logged-in user using the saved token.
  // Returns null if not logged in (or token expired).
  static Future<AppUser?> getCurrentUser() async {
    final token = await getToken();
    if (token == null) return null;

    final response = await http.get(
      Uri.parse('$baseUrl/me'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      return AppUser.fromJson(jsonDecode(response.body));
    }
    return null;
  }

  static Future<void> _saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  // Updates the logged-in user's profile (name, phone).
  static Future<AppUser> updateProfile({
    required String name,
    String? phone,
    int? avatarId,
  }) async {
    final token = await getToken();
    final response = await http.put(
      Uri.parse('$baseUrl/me'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'name': name,
        'phone': phone,
        if (avatarId != null) 'avatar_id': avatarId,
      }),
    );

    if (response.statusCode == 200) {
      return AppUser.fromJson(jsonDecode(response.body));
    }

    throw Exception(_extractError(response.body));
  }

  static String _extractError(String body) {
    try {
      final data = jsonDecode(body);
      if (data['message'] != null) return data['message'];
    } catch (_) {}
    return 'Something went wrong. Please try again.';
  }
}