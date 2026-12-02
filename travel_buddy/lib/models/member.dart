import 'package:cloud_firestore/cloud_firestore.dart';

// trips/{tripId}/members/{uid}. Name and email are copied for display.
class Member {
  final String id; // the member's UID
  final String name;
  final String email;
  final String role; // 'owner' | 'member'

  Member({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  factory Member.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Member(
      id: doc.id,
      name: d['name'] ?? '',
      email: d['email'] ?? '',
      role: d['role'] ?? 'member',
    );
  }

  String get userId => id;
  bool get isOwner => role == 'owner';
}
