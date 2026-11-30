import 'dart:convert';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:focusnflow/main.dart' as app;

Future<void> showProfile(WidgetTester tester, String email) async {
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('tab-Profile')));
  final deadline = DateTime.now().add(const Duration(seconds: 30));
  while (find.text(email).evaluate().isEmpty &&
      DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 250));
  }
  expect(find.text(email), findsOneWidget);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const enabled = bool.fromEnvironment('LIVE_AUTH_DEVICE');
  const phase = String.fromEnvironment('AUTH_RESTART_PHASE');
  const expectedUid = String.fromEnvironment('AUTH_EXPECTED_UID');
  const expectedEmail = String.fromEnvironment('AUTH_EXPECTED_EMAIL');

  testWidgets('native account persistence: $phase', (tester) async {
    expect(['seed', 'restore'], contains(phase));
    await app.main();
    final auth = FirebaseAuth.instance;
    expect(auth.app.options.projectId, 'focusnflow-myles-eziz');
    if (phase == 'seed') {
      expect(
        auth.currentUser,
        isNull,
        reason: 'Do not replace an existing session.',
      );
      final random = Random.secure();
      final suffix = List.generate(
        16,
        (_) => random.nextInt(16).toRadixString(16),
      ).join();
      final email = 'restart-$suffix@example.invalid';
      final password = List.generate(
        32,
        (_) => String.fromCharCode(65 + random.nextInt(26)),
      ).join();
      bool readyForRestart = false;
      try {
        final user = (await auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        )).user!;
        expect(user.email, email);
        await showProfile(tester, email);
        expect(await user.getIdToken(true), isNotEmpty);
        debugPrint(
          'FOCUS_RESTART_PROBE=${jsonEncode({'project': 'focusnflow-myles-eziz', 'AUTH_EXPECTED_UID': user.uid, 'AUTH_EXPECTED_EMAIL': email})}',
        );
        readyForRestart = true;
      } finally {
        if (!readyForRestart && auth.currentUser?.email == email) {
          await auth.currentUser!.delete();
          await auth.signOut();
        }
      }
    } else {
      expect(expectedUid, isNotEmpty);
      expect(
        RegExp(r'^restart-[0-9a-f]{16}@example\.invalid$')
            .hasMatch(expectedEmail),
        isTrue,
      );
      final user = auth.currentUser;
      expect(
        user?.uid,
        expectedUid,
        reason: 'Native SDK must restore the same account after process termination.',
      );
      expect(user?.email, expectedEmail);
      try {
        await showProfile(tester, expectedEmail);
        expect(await user!.getIdToken(true), isNotEmpty);
      } finally {
        if (auth.currentUser?.uid == expectedUid &&
            auth.currentUser?.email == expectedEmail) {
          await auth.signOut();
        }
      }
      await tester.pumpAndSettle();
      expect(auth.currentUser, isNull);
    }
  }, skip: !enabled);
}
