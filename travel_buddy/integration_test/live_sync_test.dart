// Phase 2 / TC1 / TC8 check against the real Firebase project and the
// local Travel Buddy API (cd api && npm run dev).
//
//   flutter test integration_test/live_sync_test.dart -d <simulator id>
//
// Uses the seed accounts from `npm run seed` (Maya and Liam). Maya uses the
// app on screen; Liam is a second Firebase app instance standing in for a
// second phone.
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:travel_buddy/firebase_options.dart';
import 'package:travel_buddy/pages/itinerary/itinerary_page.dart';
import 'package:travel_buddy/services/api_client.dart';
import 'package:travel_buddy/services/member_service.dart';
import 'package:travel_buddy/services/trip_service.dart';

const password = String.fromEnvironment('SEED_PASSWORD', defaultValue: 'TravelBuddy123');

Future<void> waitFor(WidgetTester tester, Finder finder,
    {Duration timeout = const Duration(seconds: 20)}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 200));
    if (finder.evaluate().isNotEmpty) return;
  }
  final onScreen = find
      .byType(Text)
      .evaluate()
      .map((e) => (e.widget as Text).data ?? (e.widget as Text).textSpan?.toPlainText())
      .whereType<String>()
      .join(' | ');
  throw TestFailure('Timed out waiting for $finder\nOn screen: $onScreen');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('two accounts share a trip and see itinerary changes live', (tester) async {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    final second = await Firebase.initializeApp(
      name: 'second-phone',
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Maya on this phone, Liam on the "second phone".
    final mayaAuth = FirebaseAuth.instance;
    await mayaAuth.signOut();
    await mayaAuth.signInWithEmailAndPassword(email: 'maya.seed@example.com', password: password);
    final liamAuth = FirebaseAuth.instanceFor(app: second);
    await liamAuth.signInWithEmailAndPassword(email: 'liam.seed@example.com', password: password);
    final liamDb = FirebaseFirestore.instanceFor(app: second);
    final liamUid = liamAuth.currentUser!.uid;

    // Maya creates a trip (trip + owner member doc in one batch).
    final tripId = await TripService.createTrip(
      name: 'Live Sync Test',
      destination: 'Penang, Malaysia',
      startDate: '2026-12-10',
      endDate: '2026-12-12',
      budgetCents: 100000,
      baseCurrency: 'MYR',
      cover: 'beach',
    );

    try {
      // Before joining, Liam cannot read the trip.
      await expectLater(
        liamDb.collection('trips').doc(tripId).get(),
        throwsA(isA<FirebaseException>().having((e) => e.code, 'code', 'permission-denied')),
      );

      // Maya invites Liam through the API; Liam accepts with the token from
      // his invitation alert.
      await MemberService.sendInvitation(tripId: tripId, email: 'liam.seed@example.com');
      final alerts = await liamDb
          .collection('users')
          .doc(liamUid)
          .collection('alerts')
          .where('tripId', isEqualTo: tripId)
          .where('type', isEqualTo: 'invitation')
          .get();
      expect(alerts.docs, hasLength(1));
      final token = alerts.docs.first.data()['inviteToken'] as String;
      final liamToken = await liamAuth.currentUser!.getIdToken();
      final accept = await http.post(
        Uri.parse('${ApiClient.baseUrl}/api/invitations/$token/accept'),
        headers: {'Authorization': 'Bearer $liamToken'},
      );
      expect(accept.statusCode, 200, reason: accept.body);
      expect(jsonDecode(accept.body)['tripId'], tripId);

      // Liam now sees the trip in his "my trips" query.
      final liamTrips = await liamDb
          .collection('trips')
          .where('memberIds', arrayContains: liamUid)
          .get();
      expect(liamTrips.docs.map((d) => d.id), contains(tripId));

      // Maya has the itinerary open.
      await tester.pumpWidget(MaterialApp(
        home: ItineraryPage(
          tripId: tripId,
          tripStartDate: '2026-12-10',
          tripEndDate: '2026-12-12',
        ),
      ));
      await waitFor(tester, find.text('No activities yet.'));

      // TC1: Liam adds an activity on his phone...
      final added = DateTime.now();
      await liamDb.collection('trips').doc(tripId).collection('itinerary').add({
        'activity': 'Penang Hill funicular',
        'date': '2026-12-11',
        'startTime': '09:30',
        'endTime': '',
        'location': 'Air Itam',
        'category': 'Activities',
        'notes': '',
        'createdBy': liamUid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // ...and it appears on Maya's screen without refreshing.
      await waitFor(tester, find.text('Penang Hill funicular'));
      final seconds = DateTime.now().difference(added).inMilliseconds / 1000;
      // ignore: avoid_print
      print('TC1: activity appeared on the other account after ${seconds.toStringAsFixed(1)} s');
      expect(find.text('09:30'), findsOneWidget);

      // TC8 (Firestore half): writing an expense directly is denied.
      await expectLater(
        liamDb.collection('trips').doc(tripId).collection('expenses').add({
          'name': 'Sneaky',
          'amountCents': 100,
        }),
        throwsA(isA<FirebaseException>().having((e) => e.code, 'code', 'permission-denied')),
      );
      // Nor can a member change the API-only budget fields.
      await expectLater(
        liamDb.collection('trips').doc(tripId).update({'totalSpentCents': 0}),
        throwsA(isA<FirebaseException>().having((e) => e.code, 'code', 'permission-denied')),
      );
    } finally {
      await TripService.deleteTrip(tripId);
      await liamAuth.signOut();
      await mayaAuth.signOut();
    }
  });
}
