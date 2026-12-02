import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/activity.dart';
import 'auth_service.dart';

// Shared itinerary: trips/{tripId}/itinerary. Any trip member can read and
// write it directly, and every member sees changes live.
class ItineraryService {
  static CollectionReference<Map<String, dynamic>> _col(String tripId) =>
      FirebaseFirestore.instance.collection('trips').doc(tripId).collection('itinerary');

  // Activities ordered by date, then start time.
  static Stream<List<Activity>> streamActivities(String tripId) {
    return _col(tripId)
        .orderBy('date')
        .orderBy('startTime')
        .snapshots()
        .map((snap) => snap.docs.map(Activity.fromFirestore).toList());
  }

  static Map<String, dynamic> _fields({
    required String activity,
    required String activityDate,
    String? startTime,
    String? endTime,
    String? location,
    required String category,
    String? notes,
  }) =>
      {
        'activity': activity,
        'date': activityDate,
        'startTime': startTime ?? '',
        'endTime': endTime ?? '',
        'location': location ?? '',
        'category': category,
        'notes': notes ?? '',
      };

  static Future<void> addActivity({
    required String tripId,
    required String activity,
    required String activityDate,
    String? startTime,
    String? endTime,
    String? location,
    required String category,
    String? notes,
  }) {
    return _col(tripId).add({
      ..._fields(
        activity: activity,
        activityDate: activityDate,
        startTime: startTime,
        endTime: endTime,
        location: location,
        category: category,
        notes: notes,
      ),
      'createdBy': AuthService.currentUid,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> updateActivity({
    required String tripId,
    required String id,
    required String activity,
    required String activityDate,
    String? startTime,
    String? endTime,
    String? location,
    required String category,
    String? notes,
  }) {
    return _col(tripId).doc(id).update(_fields(
          activity: activity,
          activityDate: activityDate,
          startTime: startTime,
          endTime: endTime,
          location: location,
          category: category,
          notes: notes,
        ));
  }

  static Future<void> deleteActivity(String tripId, String id) => _col(tripId).doc(id).delete();
}
