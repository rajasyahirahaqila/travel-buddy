// Phase 4 check: invitation alert -> Accept, Settle Up (TC2), and live
// budget alerts with an in-app banner (TC4, TC5, TC6), against the real
// Firebase project and the local API (cd api && npm run dev).
//
//   flutter test integration_test/alerts_flow_test.dart -d <simulator id>
//
// Needs the seed trip (`npm run seed`) and the account created by
// auth_flow_test (itest.auth@example.com). Everything it adds is removed
// at the end.
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:travel_buddy/firebase_options.dart';
import 'package:travel_buddy/main.dart';
import 'package:travel_buddy/services/api_client.dart';

const seedPassword = String.fromEnvironment('SEED_PASSWORD', defaultValue: 'TravelBuddy123');
const tripId = 'seed-kyoto-in-autumn';
const testerEmail = 'itest.auth@example.com';
const testerPassword = 'Itest-Pass-123';

Future<void> waitFor(WidgetTester tester, Finder finder,
    {Duration timeout = const Duration(seconds: 30)}) async {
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

Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.pump(const Duration(milliseconds: 300));
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('invitation, settle up and budget alerts', (tester) async {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    // Maya (trip owner) on a "second phone".
    final mayaApp = await Firebase.initializeApp(
      name: 'maya-phone',
      options: DefaultFirebaseOptions.currentPlatform,
    );
    final mayaAuth = FirebaseAuth.instanceFor(app: mayaApp);
    await mayaAuth.signInWithEmailAndPassword(email: 'maya.seed@example.com', password: seedPassword);
    final mayaDb = FirebaseFirestore.instanceFor(app: mayaApp);
    final tripRef = mayaDb.collection('trips').doc(tripId);

    Future<Map<String, dynamic>> mayaApi(String method, String path, [Map<String, dynamic>? body]) async {
      final token = await mayaAuth.currentUser!.getIdToken();
      final uri = Uri.parse('${ApiClient.baseUrl}$path');
      final headers = {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'};
      final res = method == 'POST'
          ? await http.post(uri, headers: headers, body: jsonEncode(body ?? {}))
          : await http.delete(uri, headers: headers);
      expect(res.statusCode, inInclusiveRange(200, 201), reason: res.body);
      return jsonDecode(res.body) as Map<String, dynamic>;
    }

    Future<String> mayaAddsMyr(String name, int cents) async {
      final res = await mayaApi('POST', '/api/trips/$tripId/expenses', {
        'name': name,
        'category': 'Lodging',
        'currency': 'MYR',
        'originalAmountCents': cents,
        'paidBy': mayaAuth.currentUser!.uid,
        'splitType': 'equal',
      });
      return (res['expense'] as Map)['id'] as String;
    }

    // The tester on this phone.
    final auth = FirebaseAuth.instance;
    await auth.signOut();
    await auth.signInWithEmailAndPassword(email: testerEmail, password: testerPassword);
    final uid = auth.currentUser!.uid;

    Future<void> removeTesterFromTrip() async {
      final trip = (await tripRef.get()).data()!;
      if (!(trip['memberIds'] as List).contains(uid)) return;
      final batch = mayaDb.batch();
      batch.update(tripRef, {'memberIds': FieldValue.arrayRemove([uid])});
      batch.delete(tripRef.collection('members').doc(uid));
      await batch.commit();
    }

    await removeTesterFromTrip(); // leftover from an earlier run
    final totalBefore = (await tripRef.get()).data()!['totalSpentCents'] as int;
    expect(totalBefore, 324000, reason: 'seed trip should be untouched; rerun npm run seed');

    // 80% alerts this account already has from earlier runs.
    Future<int> budget80Count() async => (await FirebaseFirestore.instance
            .collection('users').doc(uid).collection('alerts')
            .where('tripId', isEqualTo: tripId)
            .where('type', isEqualTo: 'budget_80')
            .get())
        .size;
    final addedExpenses = <String>[];
    try {
      await tester.pumpWidget(const TravelBuddyApp());
      await waitFor(tester, find.byType(BottomNavigationBar));
      await tester.pump(const Duration(seconds: 2)); // listener's first snapshot

      // --- Invitation: banner, then Accept on the Alerts page.
      await mayaApi('POST', '/api/trips/$tripId/invitations', {'email': testerEmail});
      await waitFor(tester, find.text('Trip invitation'));
      expect(find.byKey(const ValueKey('alert-banner')), findsOneWidget);
      await tapOn(tester, find.widgetWithText(TextButton, 'View'));
      await waitFor(tester, find.text('Trip Invitations'));
      await tapOn(tester, find.widgetWithText(ElevatedButton, 'Accept').first);
      await waitFor(tester, find.text('You joined the trip! 🎉'));

      // --- TC2: Settle Up for the worked example.
      await tapOn(tester, find.text('Trips'));
      await waitFor(tester, find.text('All'));
      await tapOn(tester, find.text('All')); // the seed trip is in the past
      await waitFor(tester, find.text('Kyoto in Autumn'));
      await tapOn(tester, find.text('Kyoto in Autumn').first);
      await waitFor(tester, find.text('Settle Up'));
      await tapOn(tester, find.text('Settle Up'));
      await waitFor(tester, find.text('Payments to settle'));
      // Scroll each payment row into view (the list builds rows lazily).
      for (final (who, amount) in [
        ('Raja pays Maya', 'RM 720.00'),
        ('Sofia pays Maya', 'RM 360.00'),
        ('Sofia pays Liam', 'RM 180.00'),
      ]) {
        final row = find.textContaining(who, findRichText: true);
        await tester.scrollUntilVisible(row, 150, scrollable: find.byType(Scrollable).last);
        expect(row, findsOneWidget);
        expect(find.text(amount), findsWidgets);
      }
      // Back to the tabs (the trip page uses its own back button).
      tester.state<NavigatorState>(find.byType(Navigator).first).popUntil((r) => r.isFirst);
      await tester.pump(const Duration(seconds: 1));

      // --- TC4: RM 2,100 hotel takes the trip from 49.8% to 82.2%.
      final before80 = await budget80Count();
      addedExpenses.add(await mayaAddsMyr('Hotel (alert test)', 210000));
      await waitFor(tester, find.textContaining('82% of your RM 6,500 budget has been used'));
      expect(find.byKey(const ValueKey('alert-banner')), findsOneWidget);
      // ignore: avoid_print
      print('TC4: 80% banner shown on the other member\'s phone');

      // --- TC6: another expense above 80% creates no second 80% alert.
      addedExpenses.add(await mayaAddsMyr('Snack (alert test)', 1000));
      await tester.pump(const Duration(seconds: 3));
      expect(await budget80Count(), before80 + 1);

      // --- TC5: over 100%.
      addedExpenses.add(await mayaAddsMyr('Tea ceremony (alert test)', 120000));
      await waitFor(tester, find.textContaining('is over budget'));
      // ignore: avoid_print
      print('TC5: over-budget banner shown');

      // Unread badge on the Alerts tab, and the Alerts page lists the warnings.
      expect(find.byType(Badge), findsOneWidget);
      await tapOn(tester, find.text('Alerts').last);
      // Older invitation alerts from earlier runs can push this section down.
      await waitFor(tester, find.text('Trip Invitations'));
      await tester.scrollUntilVisible(find.text('Budget Warnings'), 200,
          scrollable: find.byType(Scrollable).last);
      // findsWidgets: the account keeps alerts from earlier test runs.
      expect(find.textContaining('Over budget: Kyoto in Autumn'), findsWidgets);
      expect(find.textContaining('Budget alert: Kyoto in Autumn'), findsWidgets);
    } finally {
      for (final id in addedExpenses) {
        await mayaApi('DELETE', '/api/trips/$tripId/expenses/$id');
      }
      await removeTesterFromTrip();
      final trip = (await tripRef.get()).data()!;
      expect(trip['totalSpentCents'], totalBefore);
      expect(trip['alert80Sent'], false);
      await mayaAuth.signOut();
      await auth.signOut();
    }
  });
}
