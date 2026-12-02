import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/invitation.dart';
import '../models/member.dart';
import 'api_client.dart';
import 'auth_service.dart';

// Trip members: trips/{tripId}/members/{uid}, plus memberIds on the trip.
class MemberService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static Stream<List<Member>> streamMembers(String tripId) {
    return _db
        .collection('trips')
        .doc(tripId)
        .collection('members')
        .orderBy('joinedAt')
        .snapshots()
        .map((snap) {
      final members = snap.docs.map(Member.fromFirestore).toList();
      // Owner first, then in joining order.
      members.sort((a, b) => (b.isOwner ? 1 : 0) - (a.isOwner ? 1 : 0));
      return members;
    });
  }

  // Owner only: removes the UID from memberIds and deletes the member
  // document in one batch. Their past expenses stay in the settlement.
  static Future<void> removeMember(String tripId, String uid) {
    final tripRef = _db.collection('trips').doc(tripId);
    final batch = _db.batch();
    batch.update(tripRef, {
      'memberIds': FieldValue.arrayRemove([uid]),
    });
    batch.delete(tripRef.collection('members').doc(uid));
    return batch.commit();
  }

  // Invites a registered user by email (Travel Buddy API). They get an
  // "invitation" alert with Accept and Decline buttons.
  static Future<void> sendInvitation({required String tripId, required String email}) =>
      ApiClient.post('/api/trips/$tripId/invitations', {'email': email.trim()});

  // Pending invitations I sent for this trip. (The security rules only let
  // the inviter and the invitee read an invitation.)
  static Stream<List<Invitation>> streamMyPendingInvitations(String tripId) {
    final uid = AuthService.currentUid;
    if (uid == null) return Stream.value(const []);
    return _db
        .collection('invitations')
        .where('tripId', isEqualTo: tripId)
        .where('invitedBy', isEqualTo: uid)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snap) => snap.docs.map(Invitation.fromFirestore).toList());
  }
}
