import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';
import 'api_config.dart';

class PendingInvitation {
  final int id;
  final int tripId;
  final String tripName;
  final String inviterName;

  PendingInvitation({
    required this.id,
    required this.tripId,
    required this.tripName,
    required this.inviterName,
  });

  factory PendingInvitation.fromJson(Map<String, dynamic> json) {
    return PendingInvitation(
      id: json['id'],
      tripId: json['trip_id'],
      tripName: json['trip_name'] ?? 'Unknown trip',
      inviterName: json['inviter_name'] ?? 'Someone',
    );
  }
}

class InvitationService {
  static final String baseUrl = ApiConfig.baseUrl;

  // Pending invitations for the logged-in user.
  static Future<List<PendingInvitation>> getMyInvitations() async {
    final token = await AuthService.getIdToken();
    final response = await http.get(
      Uri.parse('$baseUrl/invitations/mine'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body);
      return data.map((json) => PendingInvitation.fromJson(json)).toList();
    }
    return [];
  }

  // Accept or decline an invitation. action must be 'accept' or 'decline'.
  static Future<bool> respond(int invitationId, String action) async {
    final token = await AuthService.getIdToken();
    final response = await http.post(
      Uri.parse('$baseUrl/invitations/respond'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'invitation_id': invitationId, 'action': action}),
    );

    return response.statusCode == 200;
  }
}
