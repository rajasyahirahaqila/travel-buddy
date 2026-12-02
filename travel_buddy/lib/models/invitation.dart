import 'package:cloud_firestore/cloud_firestore.dart';

// invitations/{inviteId}. Created and updated only by the Travel Buddy API.
class Invitation {
  final String id;
  final String tripId;
  final String tripName;
  final String inviteeEmail;
  final String status; // 'pending' | 'accepted' | 'declined' | 'expired'

  Invitation({
    required this.id,
    required this.tripId,
    required this.tripName,
    required this.inviteeEmail,
    required this.status,
  });

  factory Invitation.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Invitation(
      id: doc.id,
      tripId: d['tripId'] ?? '',
      tripName: d['tripName'] ?? '',
      inviteeEmail: d['inviteEmail'] ?? '',
      status: d['status'] ?? 'pending',
    );
  }
}
