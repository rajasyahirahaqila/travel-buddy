// TC3 through the app UI: add a JPY expense to the MYR seed trip with the
// Add Expense form (currency picker + converted preview), against the real
// Firebase project and the local API (cd api && npm run dev).
//
//   flutter test integration_test/expense_flow_test.dart -d <simulator id>
//
// Needs the seed data from `npm run seed`. The expense is deleted at the end.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:travel_buddy/firebase_options.dart';
import 'package:travel_buddy/main.dart';
import 'package:travel_buddy/services/expense_service.dart';

const password = String.fromEnvironment('SEED_PASSWORD', defaultValue: 'TravelBuddy123');
const tripId = 'seed-kyoto-in-autumn';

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
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> typeInto(WidgetTester tester, Finder finder, String text) async {
  final controller = tester.widget<TextField>(finder).controller!;
  controller.value = TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );
  await tester.pump();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('add a JPY expense to a MYR trip through the form', (tester) async {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    final auth = FirebaseAuth.instance;
    await auth.signOut();
    await auth.signInWithEmailAndPassword(email: 'maya.seed@example.com', password: password);

    final tripRef = FirebaseFirestore.instance.collection('trips').doc(tripId);
    final before = (await tripRef.get()).data()!;
    final totalBefore = before['totalSpentCents'] as int;

    await tester.pumpWidget(const TravelBuddyApp());
    await waitFor(tester, find.byType(BottomNavigationBar));

    // Wallet tab -> the seed trip.
    await tapOn(tester, find.text('Wallet'));
    await waitFor(tester, find.text('Recent Expenses'));
    await waitFor(tester, find.text('Machiya townhouse'));
    // Foreign expenses show the original amount under the converted one.
    expect(find.text('JPY 60,000'), findsOneWidget);

    await tapOn(tester, find.text('Add Expense'));
    await waitFor(tester, find.text('What was it for?'));
    await waitFor(tester, find.text('Maya')); // payer chips loaded

    // Pick JPY with the currency selector.
    await tapOn(tester, find.text('RM').first);
    await waitFor(tester, find.text('Currency paid in'));
    await tester.scrollUntilVisible(find.text('JPY'), 200, scrollable: find.byType(Scrollable).last);
    await tapOn(tester, find.text('JPY'));

    await typeInto(tester, find.widgetWithText(TextField, '0.00').first, '30000');
    await typeInto(
      tester,
      find.widgetWithText(TextField, 'e.g. Dinner, Hotel, Transport'),
      'Integration test dinner',
    );

    // Converted preview from /api/currency/rate.
    await waitFor(tester, find.textContaining('≈ RM'));
    await waitFor(tester, find.textContaining('(1 JPY = '));

    await tapOn(tester, find.textContaining('Add Expense •'));
    await waitFor(tester, find.text('Expense added successfully.'));

    // TC3: original amount, rate, rate date and converted amount stored;
    // the trip total went up by the converted amount.
    final added = await tripRef
        .collection('expenses')
        .where('name', isEqualTo: 'Integration test dinner')
        .get();
    expect(added.docs, hasLength(1));
    final e = added.docs.first.data();
    final rate = (e['exchangeRate'] as num).toDouble();
    expect(e['currency'], 'JPY');
    expect(e['originalAmountCents'], 3000000);
    expect(rate, greaterThan(0.01));
    expect(rate, lessThan(0.1));
    expect(e['rateDate'], isA<String>());
    expect(e['amountCents'], (3000000 * rate).round());
    expect((e['splits'] as Map).values.fold<int>(0, (a, b) => a + (b as int)), e['amountCents']);
    final after = (await tripRef.get()).data()!;
    expect(after['totalSpentCents'], totalBefore + (e['amountCents'] as int));

    // The new expense shows in the list without refreshing.
    await waitFor(tester, find.text('Integration test dinner'));
    // ignore: avoid_print
    print('TC3: JPY 30,000 -> ${e['amountCents']} sen at 1 JPY = $rate MYR (${e['rateDate']})');

    // Clean up through the API so the seed trip keeps its totals.
    await ExpenseService.deleteExpense(tripId, added.docs.first.id);
    expect((await tripRef.get()).data()!['totalSpentCents'], totalBefore);
    await auth.signOut();
  });
}
