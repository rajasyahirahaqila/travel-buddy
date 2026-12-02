import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/trip.dart';
import 'api_client.dart';
import 'auth_service.dart';

// Trips in Cloud Firestore: trips/{tripId}. Reads are live streams.
class TripService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static CollectionReference<Map<String, dynamic>> get _trips => _db.collection('trips');

  static DocumentReference<Map<String, dynamic>> tripRef(String tripId) => _trips.doc(tripId);

  // Trips the signed-in user belongs to, ordered by start date.
  static Stream<List<Trip>> streamMyTrips() {
    final uid = AuthService.currentUid;
    if (uid == null) return Stream.value(const []);
    return _trips
        .where('memberIds', arrayContains: uid)
        .orderBy('startDate')
        .snapshots()
        .map((snap) => snap.docs.map(Trip.fromFirestore).toList());
  }

  // One trip; emits null if it is deleted or the user is removed from it.
  static Stream<Trip?> streamTrip(String tripId) {
    return tripRef(tripId)
        .snapshots()
        .map<Trip?>((doc) => doc.exists ? Trip.fromFirestore(doc) : null)
        .transform(StreamTransformer<Trip?, Trip?>.fromHandlers(
          handleError: (error, stack, sink) {
            // A removed member loses read access: treat it like a deleted trip.
            if (error is FirebaseException && error.code == 'permission-denied') {
              sink.add(null);
            } else {
              sink.addError(error, stack);
            }
          },
        ));
  }

  // Creates the trip and the owner's member document in one batch.
  static Future<String> createTrip({
    required String name,
    required String destination,
    required String startDate,
    required String endDate,
    required int budgetCents,
    required String baseCurrency,
    String? description,
    required String cover,
    String? coverImageUrl,
  }) async {
    final me = await AuthService.getCurrentUser();
    if (me == null) throw Exception('Please log in again.');

    final ref = _trips.doc();
    final batch = _db.batch();
    batch.set(ref, {
      'name': name,
      'destination': destination,
      'startDate': startDate,
      'endDate': endDate,
      'budgetCents': budgetCents,
      'baseCurrency': baseCurrency,
      'description': description ?? '',
      'cover': cover,
      'coverImageUrl': coverImageUrl ?? '',
      'createdBy': me.id,
      'memberIds': [me.id],
      'totalSpentCents': 0,
      'percentUsed': 0,
      'alert80Sent': false,
      'alert100Sent': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(ref.collection('members').doc(me.id), {
      'name': me.name,
      'email': me.email,
      'role': 'owner',
      'joinedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return ref.id;
  }

  // Owner only (enforced by the security rules). The base currency can
  // only change while nothing has been spent.
  static Future<void> updateTrip({
    required String id,
    required String name,
    required String destination,
    required String startDate,
    required String endDate,
    required int budgetCents,
    String? baseCurrency,
    String? description,
    required String cover,
    String? coverImageUrl,
  }) {
    return tripRef(id).update({
      'name': name,
      'destination': destination,
      'startDate': startDate,
      'endDate': endDate,
      'budgetCents': budgetCents,
      'baseCurrency': ?baseCurrency,
      'description': description ?? '',
      'cover': cover,
      'coverImageUrl': ?coverImageUrl,
    });
  }

  // Deletes the trip and everything under it (expenses, itinerary,
  // members) through the API, since the app cannot delete expenses.
  static Future<void> deleteTrip(String id) => ApiClient.delete('/api/trips/$id');
}
