import 'package:cloud_firestore/cloud_firestore.dart';

// A Travel Buddy account, stored in Firestore at users/{uid}.
class AppUser {
  final String id; // Firebase Auth UID
  final String name;
  final String email;
  final String? phone;
  final int avatarId; // 1-8 = bundled avatar, 0 = none
  final String? avatarUrl; // uploaded photo (Cloudinary), optional

  AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.avatarId = 0,
    this.avatarUrl,
  });

  factory AppUser.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return AppUser(
      id: doc.id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'],
      avatarId: (data['avatarId'] as num?)?.toInt() ?? 0,
      avatarUrl: (data['avatarUrl'] as String?)?.isNotEmpty == true
          ? data['avatarUrl']
          : null,
    );
  }
}
