import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/member.dart';
import '../models/invitation.dart';
import 'api_config.dart';

class MemberService {
  static final String membersUrl = '${ApiConfig.baseUrl}/members';
  static final String invitationsUrl = '${ApiConfig.baseUrl}/invitations';

  // GET /api/members?trip_id=X — confirmed members of a trip.
  static Future<List<Member>> getMembers(int tripId) async {
    final response = await http.get(
      Uri.parse('$membersUrl?trip_id=$tripId'),
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((item) => Member.fromJson(item)).toList();
    }

    throw Exception('Failed to load members: ${response.body}');
  }

  // GET /api/invitations?trip_id=X — pending invitations for a trip.
  static Future<List<Invitation>> getInvitations(int tripId) async {
    final response = await http.get(
      Uri.parse('$invitationsUrl?trip_id=$tripId'),
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((item) => Invitation.fromJson(item)).toList();
    }

    throw Exception('Failed to load invitations: ${response.body}');
  }

  // POST /api/invitations — invite someone by email.
  static Future<void> sendInvitation({
    required int tripId,
    required int invitedBy,
    required String inviteeEmail,
  }) async {
    final response = await http.post(
      Uri.parse(invitationsUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'trip_id': tripId,
        'invited_by': invitedBy,
        'invitee_email': inviteeEmail,
      }),
    );

    if (response.statusCode != 201) {
      throw Exception('Failed to send invitation: ${response.body}');
    }
  }

  // DELETE /api/members/{id} — remove a member from the trip.
  static Future<void> removeMember(int memberId) async {
    final response = await http.delete(
      Uri.parse('$membersUrl/$memberId'),
    );

    if (response.statusCode != 200) {
      // The backend returns 403 with a message if it's the owner.
      final body = jsonDecode(response.body);
      throw Exception(body['message'] ?? 'Failed to remove member');
    }
  }
}