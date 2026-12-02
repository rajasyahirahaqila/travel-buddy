// Phase 1 check: register, friendly errors, log in, profile and log out,
// against the real Firebase project.
//
//   flutter test integration_test/auth_flow_test.dart -d <simulator id>
//
// Uses the account itest.auth@example.com (deleted and recreated each run).
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:travel_buddy/firebase_options.dart';
import 'package:travel_buddy/main.dart';

const email = 'itest.auth@example.com';
const password = 'Itest-Pass-123';
const name = 'Integration Tester';

Finder field(String label) => find.widgetWithText(TextField, label);

// pumpAndSettle cannot wait for network calls, so poll until [finder] shows.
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

// Sets a text field's value through its controller. (WidgetTester.enterText
// does not reliably replace text in an obscured field after it loses focus.)
Future<void> typeInto(WidgetTester tester, Finder finder, String text) async {
  final controller = tester.widget<TextField>(finder).controller!;
  controller.value = TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );
  await tester.pump();
}

// Closes the keyboard, scrolls [finder] into view, then taps it.
Future<void> tapOn(WidgetTester tester, Finder finder) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pump();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('register, errors, login, profile, logout', (tester) async {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    final auth = FirebaseAuth.instance;

    // Start clean: remove the test account if an earlier run left it.
    await auth.signOut();
    try {
      final cred = await auth.signInWithEmailAndPassword(email: email, password: password);
      await cred.user!.delete();
    } on FirebaseAuthException catch (_) {}
    await auth.signOut();

    await tester.pumpWidget(const TravelBuddyApp());
    await waitFor(tester, find.text('Welcome Back'));

    // Weak password on sign up.
    await tapOn(tester, find.text('Sign Up'));
    await tester.pumpAndSettle();
    await typeInto(tester, field('Full Name'), name);
    await typeInto(tester, field('Email'), email);
    await typeInto(tester, field('Phone (optional)'), '0123456789');
    await typeInto(tester, field('Password'), '123');
    await tapOn(tester, find.widgetWithText(ElevatedButton, 'Create Account'));
    await waitFor(tester, find.textContaining('Password is too weak'));

    // Successful sign up returns to the login screen.
    await typeInto(tester, field('Password'), password);
    await tapOn(tester, find.widgetWithText(ElevatedButton, 'Create Account'));
    await waitFor(tester, find.text('Account created! Please log in.'));
    await waitFor(tester, find.text('Welcome Back'));
    expect(auth.currentUser, isNull);

    // users/{uid} is checked after login: the rules only let a user read
    // their own profile.
    final users = FirebaseFirestore.instance.collection('users');

    // Same email again -> friendly message.
    await tapOn(tester, find.text('Sign Up'));
    await tester.pumpAndSettle();
    await typeInto(tester, field('Full Name'), name);
    await typeInto(tester, field('Email'), email);
    await typeInto(tester, field('Password'), password);
    await tapOn(tester, find.widgetWithText(ElevatedButton, 'Create Account'));
    await waitFor(tester, find.textContaining('An account already exists'));
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Wrong password.
    await typeInto(tester, field('Email'), email);
    await typeInto(tester, field('Password'), 'wrong-password');
    await tapOn(tester, find.widgetWithText(ElevatedButton, 'Log In'));
    await waitFor(tester, find.text('Incorrect email or password.'));

    // Correct login -> main app.
    await typeInto(tester, field('Password'), password);
    await tapOn(tester, find.widgetWithText(ElevatedButton, 'Log In'));
    await waitFor(tester, find.byType(BottomNavigationBar));
    final uid = auth.currentUser!.uid;
    final profile = await users.doc(uid).get();
    expect(profile.data(), containsPair('name', name));
    expect(profile.data(), containsPair('email', email));
    expect(profile.data(), containsPair('phone', '0123456789'));
    expect(auth.currentUser!.displayName, name);

    // Profile tab shows the Firestore profile; edit the phone number.
    await tapOn(tester, find.text('Profile'));
    await waitFor(tester, find.text(email));
    await tapOn(tester, find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await typeInto(tester, field('Phone'), '0199999999');
    await tapOn(tester, find.text('Save Changes'));
    await waitFor(tester, find.byIcon(Icons.edit_outlined));
    expect((await users.doc(uid).get()).data(), containsPair('phone', '0199999999'));

    // Log out -> login screen.
    await tapOn(tester, find.widgetWithText(OutlinedButton, 'Log Out'));
    await tester.pumpAndSettle();
    await tapOn(tester, find.widgetWithText(TextButton, 'Log Out'));
    await waitFor(tester, find.text('Welcome Back'));
    expect(auth.currentUser, isNull);
  });
}
