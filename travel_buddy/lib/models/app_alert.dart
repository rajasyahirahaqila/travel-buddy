import 'package:cloud_firestore/cloud_firestore.dart';

// users/{uid}/alerts/{alertId}, written by the Travel Buddy API.
class AppAlert {
  final String id;
  final String tripId;
  final String type; // budget_80 | budget_100 | invitation | new_expense
  final String title;
  final String body;
  final String? inviteToken; // only for "invitation"
  final bool isRead;
  final DateTime? createdAt;

  AppAlert({
    required this.id,
    required this.tripId,
    required this.type,
    required this.title,
    required this.body,
    this.inviteToken,
    required this.isRead,
    this.createdAt,
  });

  factory AppAlert.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return AppAlert(
      id: doc.id,
      tripId: d['tripId'] ?? '',
      type: d['type'] ?? '',
      title: d['title'] ?? '',
      body: d['body'] ?? '',
      inviteToken: d['inviteToken'],
      isRead: d['isRead'] == true,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  bool get isBudget => type == 'budget_80' || type == 'budget_100';
  bool get isInvitation => type == 'invitation';
}
