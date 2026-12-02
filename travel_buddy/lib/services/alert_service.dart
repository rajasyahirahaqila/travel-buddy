import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_alert.dart';
import 'api_client.dart';
import 'auth_service.dart';

// In-app alerts at users/{uid}/alerts, written by the Travel Buddy API
// (budget 80%/100%, invitations, new expenses). No remote push: the app
// listens to this collection while it is running.
class AlertService {
  static CollectionReference<Map<String, dynamic>>? _col() {
    final uid = AuthService.currentUid;
    if (uid == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(uid).collection('alerts');
  }

  static Query<Map<String, dynamic>>? query() =>
      _col()?.orderBy('createdAt', descending: true).limit(100);

  static Stream<List<AppAlert>> streamAlerts() {
    final q = query();
    if (q == null) return Stream.value(const []);
    return q.snapshots().map((s) => s.docs.map(AppAlert.fromFirestore).toList());
  }

  static Stream<int> streamUnreadCount() {
    final col = _col();
    if (col == null) return Stream.value(0);
    return col.where('isRead', isEqualTo: false).snapshots().map((s) => s.size);
  }

  // The rules only allow the app to change isRead.
  static Future<void> markRead(String alertId) async {
    await _col()?.doc(alertId).update({'isRead': true});
  }

  static Future<void> markAllRead(List<AppAlert> alerts) async {
    final col = _col();
    if (col == null) return;
    final unread = alerts.where((a) => !a.isRead).toList();
    if (unread.isEmpty) return;
    final batch = FirebaseFirestore.instance.batch();
    for (final a in unread) {
      batch.update(col.doc(a.id), {'isRead': true});
    }
    await batch.commit();
  }

  // Joins the trip. Returns its id.
  static Future<String> acceptInvitation(String token) async {
    final res = await ApiClient.post('/api/invitations/$token/accept');
    return res['tripId'] as String;
  }

  static Future<void> declineInvitation(String token) =>
      ApiClient.post('/api/invitations/$token/decline');
}
