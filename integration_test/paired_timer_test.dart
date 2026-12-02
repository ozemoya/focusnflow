import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:focusnflow/study/study_api.dart';
import 'package:focusnflow/study/shared_timer.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const phase = String.fromEnvironment('PAIRED_TIMER_PHASE');
  testWidgets('paired native shared timer: $phase', (tester) async {
    const options = FirebaseOptions(
      apiKey: 'ADemoProjectApiKey000000000000000000000',
      appId: '1:1:android:1',
      messagingSenderId: '1',
      projectId: 'demo-focusnflow',
    );
    final firebase = await Firebase.initializeApp(
      name: 'paired-demo',
      options: options,
    );
    final auth = FirebaseAuth.instanceFor(app: firebase),
        db = FirebaseFirestore.instanceFor(app: firebase),
        functions = FirebaseFunctions.instanceFor(
          app: firebase,
          region: 'us-east1',
        );
    await auth.useAuthEmulator('10.0.2.2', 9099);
    db.useFirestoreEmulator('10.0.2.2', 8185);
    functions.useFunctionsEmulator('10.0.2.2', 5001);
    expect(firebase.options.projectId, 'demo-focusnflow');
    const password = 'Only-a-local-emulator-fixture-123!';
    final alice = phase != 'pause';
    if (phase == 'seed') {
      await auth.createUserWithEmailAndPassword(
        email: 'paired-a@example.invalid',
        password: password,
      );
    } else {
      await auth.signInWithEmailAndPassword(
        email: alice ? 'paired-a@example.invalid' : 'paired-b@example.invalid',
        password: password,
      );
    }
    final api = StudyApi(db, functions, auth.currentUser!.uid);
    if (phase == 'seed') {
      final bobApp = await Firebase.initializeApp(
        name: 'paired-bob',
        options: options,
      );
      final bobAuth = FirebaseAuth.instanceFor(app: bobApp);
      await bobAuth.useAuthEmulator('10.0.2.2', 9099);
      await bobAuth.createUserWithEmailAndPassword(
        email: 'paired-b@example.invalid',
        password: password,
      );
      final bobApi = StudyApi(
        FirebaseFirestore.instanceFor(app: bobApp),
        FirebaseFunctions.instanceFor(app: bobApp, region: 'us-east1'),
        bobAuth.currentUser!.uid,
      );
      bobApi.db.useFirestoreEmulator('10.0.2.2', 8185);
      bobApi.functions.useFunctionsEmulator('10.0.2.2', 5001);
      final start = DateTime.now()
          .add(const Duration(hours: 2))
          .millisecondsSinceEpoch;
      for (final actor in [api, bobApi]) {
        await actor.command({
          'action': 'setAvailability',
          'windows': [
            {'start': start - 60000, 'end': start + 7200000},
          ],
        });
      }
      await api.command({
        'action': 'createGroup',
        'groupId': 'nativePair',
        'name': 'Paired native test',
        'course': 'Synthetic',
        'capacity': 2,
      });
      await bobApi.command({'action': 'joinGroup', 'groupId': 'nativePair'});
      await api.command({
        'action': 'proposeSession',
        'groupId': 'nativePair',
        'sessionId': 'shared',
        'title': 'Two-emulator check',
        'start': start,
        'end': start + 3600000,
        'participants': [api.uid, bobApi.uid],
      });
      await api.command({
        'action': 'acceptSession',
        'groupId': 'nativePair',
        'sessionId': 'shared',
        'revision': 0,
      });
      await api.command({
        'action': 'timer',
        'groupId': 'nativePair',
        'sessionId': 'shared',
        'transition': 'start',
        'minutes': 60,
        'revision': 0,
        'operationId': 'nativeStart',
      });
    }
    final before =
        (await db
                .doc('groups/nativePair/timers/shared')
                .get(const GetOptions(source: Source.server)))
            .data()!;
    expect(before['phase'], phase == 'observe' ? 'paused' : 'running');
    expect(before['revision'], phase == 'observe' ? 2 : 1);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff285742)),
        ),
        home: Scaffold(
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SharedTimer(
                api: api,
                groupId: 'nativePair',
                sessionId: 'shared',
              ),
            ),
          ),
        ),
      ),
    );
    final label = phase == 'observe' ? 'Resume' : 'Pause';
    final deadline = DateTime.now().add(const Duration(seconds: 30));
    while (find.text(label).evaluate().isEmpty &&
        DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text(label), findsOneWidget);
    final button = find.ancestor(
      of: find.text(label),
      matching: find.byType(FilledButton),
    );
    while (tester.widget<FilledButton>(button).onPressed == null &&
        DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(
      tester.widget<FilledButton>(button).onPressed,
      isNotNull,
      reason: 'Wait for confirmed server state, not the first cached snapshot.',
    );
    if (phase != 'seed') {
      await tester.tap(find.text(label));
      Map<String, dynamic> after = before;
      final expected = phase == 'pause' ? 'paused' : 'running';
      final responseDeadline = DateTime.now().add(const Duration(seconds: 30));
      do {
        await tester.pump(const Duration(milliseconds: 300));
        after =
            (await db
                    .doc('groups/nativePair/timers/shared')
                    .get(const GetOptions(source: Source.server)))
                .data()!;
      } while (after['phase'] != expected &&
          DateTime.now().isBefore(responseDeadline));
      expect(after['phase'], phase == 'pause' ? 'paused' : 'running');
      expect(after['revision'], phase == 'pause' ? 2 : 3);
      debugPrint('PAIRED_NATIVE_VERIFIED=$phase revision=${after['revision']}');
    } else {
      debugPrint('PAIRED_NATIVE_VERIFIED=seed revision=1');
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 200));
  }, skip: phase.isEmpty);
}
