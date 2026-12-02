import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/auth/account_service.dart';
import 'package:focusnflow/profile/profile_store.dart';
import 'package:focusnflow/profile/profile_page.dart';

const owner = Account(uid: 'test-owner', email: 'test@example.invalid');

class ProfileSession implements SessionService {
  ProfileSession() {
    events = StreamController<Account?>.broadcast(
      onListen: () => events.add(owner),
    );
  }
  late final StreamController<Account?> events;
  @override
  Stream<Account?> watchAccount() => events.stream;
  @override
  Future<void> signOut() async => events.add(null);
  @override
  Future<Account> signIn(String email, String password) =>
      throw UnimplementedError();
  @override
  Future<void> resetPassword(String email) async {}
}

class Profiles implements ProfileStore {
  StudyProfile? value = const StudyProfile('Original', false);
  bool readFails = false, saveFails = false;
  int writes = 0;
  StudyProfile? saved;
  Completer<void>? pending;
  @override
  Future<StudyProfile?> read(String uid) async {
    if (readFails) throw StateError('private diagnostics');
    return value;
  }

  @override
  Future<void> save(String uid, StudyProfile profile) async {
    writes++;
    saved = profile;
    if (saveFails) throw StateError('private diagnostics');
    await pending?.future;
  }
}

class NoOwner extends Fake implements FirebaseAuth {
  @override
  User? get currentUser => null;
}

class NoDatabase extends Fake implements FirebaseFirestore {}

Future<void> open(
  WidgetTester tester,
  ProfileSession session,
  Profiles store,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: ProfilePage(account: owner, session: session, store: store),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a new account can create its first profile', (tester) async {
    final session = ProfileSession();
    final store = Profiles()..value = null;
    addTearDown(session.events.close);
    await open(tester, session, store);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('profile-name')))
          .controller!
          .text,
      isEmpty,
    );
    await tester.enterText(
      find.byKey(const Key('profile-name')),
      'First profile',
    );
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(store.writes, 1);
    expect(find.text('Profile saved.'), findsOneWidget);
  });
  testWidgets(
    'profile editor scrolls without overflow on enlarged narrow layout',
    (tester) async {
      tester.view.physicalSize = const Size(320, 760);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final session = ProfileSession();
      addTearDown(session.events.close);
      await open(tester, session, Profiles());
      await tester.ensureVisible(find.text('Save profile'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
  test('display name validates blank and length boundaries', () {
    expect(validateDisplayName('  '), isNotNull);
    expect(validateDisplayName('A'), isNull);
    expect(validateDisplayName('a' * 80), isNull);
    expect(validateDisplayName('a' * 81), isNotNull);
  });
  test(
    'unauthenticated repository operations never reach the database',
    () async {
      final store = FirestoreProfileStore(NoDatabase(), NoOwner());
      await expectLater(store.read(owner.uid), throwsA(isA<StateError>()));
      await expectLater(
        store.save(owner.uid, const StudyProfile('Name', true)),
        throwsA(isA<StateError>()),
      );
    },
  );
  testWidgets('loads owner profile and saves trimmed name and preference', (
    tester,
  ) async {
    final session = ProfileSession();
    final store = Profiles();
    addTearDown(session.events.close);
    await open(tester, session, store);
    expect(find.text('Original'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('profile-name')),
      '  Updated  ',
    );
    await tester.tap(find.byType(SwitchListTile));
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(store.saved?.displayName, 'Updated');
    expect(store.saved?.reminders, isTrue);
    expect(find.text('Profile saved.'), findsOneWidget);
  });
  testWidgets('invalid name causes no write', (tester) async {
    final session = ProfileSession();
    final store = Profiles();
    addTearDown(session.events.close);
    await open(tester, session, store);
    await tester.enterText(find.byKey(const Key('profile-name')), '   ');
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(store.writes, 0);
    expect(find.text('Enter a display name.'), findsOneWidget);
  });
  testWidgets('pending save locks action and sign-out clears private fields', (
    tester,
  ) async {
    final session = ProfileSession();
    final store = Profiles()..pending = Completer<void>();
    addTearDown(session.events.close);
    await open(tester, session, store);
    final controller = tester
        .widget<TextFormField>(find.byKey(const Key('profile-name')))
        .controller!;
    await tester.tap(find.text('Save profile'));
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    session.events.add(null);
    await tester.pumpAndSettle();
    expect(controller.text, isEmpty);
    expect(find.byKey(const Key('profile-name')), findsNothing);
    store.pending!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Profile saved.'), findsNothing);
  });
  testWidgets('load failure is safe and can retry', (tester) async {
    final session = ProfileSession();
    final store = Profiles()..readFails = true;
    addTearDown(session.events.close);
    await open(tester, session, store);
    expect(
      find.text('Could not load your profile. Try again.'),
      findsOneWidget,
    );
    expect(find.textContaining('private diagnostics'), findsNothing);
    store.readFails = false;
    await tester.tap(find.text('Retry loading'));
    await tester.pumpAndSettle();
    expect(find.text('Original'), findsOneWidget);
  });
  testWidgets('failed write is not reported as saved', (tester) async {
    final session = ProfileSession();
    final store = Profiles()..saveFails = true;
    addTearDown(session.events.close);
    await open(tester, session, store);
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile saved.'), findsNothing);
    expect(find.textContaining('Could not save your profile.'), findsOneWidget);
  });
}
