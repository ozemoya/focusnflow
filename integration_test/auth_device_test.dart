import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:focusnflow/main.dart' as app;

Future<void> waitFor(WidgetTester tester, Finder finder) async {
  final deadline = DateTime.now().add(const Duration(seconds: 45));
  while (finder.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 250));
  }
  expect(finder, findsOneWidget);
  await tester.pumpAndSettle();
}

Future<void> submit(WidgetTester tester, String label) async {
  await tester.pumpAndSettle();
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const enabled = bool.fromEnvironment('LIVE_AUTH_DEVICE');

  testWidgets('native email registration, denial, login and sign-out', (
    tester,
  ) async {
    final random = Random.secure();
    final suffix = List.generate(
      16,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
    final email = 'native-$suffix@example.invalid';
    final password = List.generate(
      32,
      (_) => String.fromCharCode(65 + random.nextInt(26)),
    ).join();
    await app.main();
    tester.testTextInput.register();
    addTearDown(tester.testTextInput.unregister);
    final auth = FirebaseAuth.instance;
    expect(auth.app.options.projectId, 'focusnflow-myles-eziz');
    expect(
      auth.currentUser,
      isNull,
      reason: 'Use a dedicated signed-out test installation; do not replace an existing session.',
    );
    String? createdUid;
    try {
      await waitFor(tester, find.byKey(const Key('tab-Profile')));
      await tester.tap(find.byKey(const Key('tab-Profile')));
      await waitFor(tester, find.text('Not signed in'));
      await tester.tap(find.text('Account & courses'));
      await waitFor(tester, find.byKey(const Key('account-mode')));
      await tester.tap(find.byKey(const Key('account-mode')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('account-email')), email);
      await tester.enterText(
        find.byKey(const Key('account-password')),
        password,
      );
      await tester.enterText(
        find.byKey(const Key('account-confirmation')),
        password,
      );
      await submit(tester, 'Create account');
      await waitFor(tester, find.text('Sign out'));
      expect(find.text(email), findsOneWidget);
      createdUid = auth.currentUser!.uid;
      expect(auth.currentUser!.email, email);

      await tester.tap(find.text('Sign out'));
      await waitFor(tester, find.text('Not signed in'));
      expect(auth.currentUser, isNull);
      await tester.tap(find.text('Account & courses'));
      await waitFor(tester, find.byKey(const Key('account-email')));
      await tester.enterText(find.byKey(const Key('account-email')), email);
      await tester.enterText(
        find.byKey(const Key('account-password')),
        '$password-wrong',
      );
      await submit(tester, 'Sign in');
      await waitFor(
        tester,
        find.text(
          'We could not sign you in. Check your details or reset your password.',
        ),
      );
      expect(auth.currentUser, isNull);

      await tester.enterText(
        find.byKey(const Key('account-password')),
        password,
      );
      await tester.pumpAndSettle();
      expect(
        tester
                .widget<TextFormField>(
                  find.byKey(const Key('account-password')),
                )
                .controller!
                .text ==
            password,
        isTrue,
        reason: 'The native text-input edit must settle before submitting.',
      );
      await submit(tester, 'Sign in');
      await waitFor(tester, find.text('Sign out'));
      expect(find.text(email), findsOneWidget);
      expect(auth.currentUser!.uid, createdUid);
      expect(await auth.currentUser!.getIdToken(true), isNotEmpty);
    } finally {
      var user = auth.currentUser;
      if (user == null && createdUid != null) {
        user = (await auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        )).user;
      }
      if (user != null && user.email == email) {
        if (createdUid != null) expect(user.uid, createdUid);
        await user.delete();
        await auth.signOut();
      }
    }
    await waitFor(tester, find.text('Not signed in'));
    expect(auth.currentUser, isNull);
  }, skip: !enabled);
}
