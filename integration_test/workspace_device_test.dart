import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:focusnflow/main.dart' as app;
import 'package:focusnflow/auth/firebase_account_service.dart';
import 'package:focusnflow/profile/profile_store.dart';
import 'package:focusnflow/app_services.dart';
import 'package:focusnflow/study/study_api.dart';
import 'package:focusnflow/study/groups.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('native workspace uses local Firebase emulators', (tester) async {
    AppServices.emulatorMode = true;
    const options = FirebaseOptions(
      apiKey: 'ADemoProjectApiKey000000000000000000000',
      appId: '1:1:android:1',
      messagingSenderId: '1',
      projectId: 'demo-focusnflow',
      storageBucket: 'demo-focusnflow.appspot.com',
    );
    final firebase = await Firebase.initializeApp(
      name: 'workspace-demo',
      options: options,
    );
    final auth = FirebaseAuth.instanceFor(app: firebase),
        db = FirebaseFirestore.instanceFor(app: firebase),
        functions = FirebaseFunctions.instanceFor(
          app: firebase,
          region: 'us-east1',
        ),
        storage = FirebaseStorage.instanceFor(app: firebase);
    await auth.useAuthEmulator('10.0.2.2', 9099);
    db.useFirestoreEmulator('10.0.2.2', 8185);
    functions.useFunctionsEmulator('10.0.2.2', 5001);
    await storage.useStorageEmulator('10.0.2.2', 9199);
    final suffix = DateTime.now().microsecondsSinceEpoch;
    final user = (await auth.createUserWithEmailAndPassword(
      email: 'native-$suffix@example.invalid',
      password: 'Local-emulator-only-123!',
    )).user!;
    final api = StudyApi(db, functions, user.uid),
        profile = FirestoreProfileStore(db, auth);
    await profile.save(user.uid, const StudyProfile('Demo reader', false));
    final when = DateTime.now()
        .add(const Duration(hours: 2))
        .millisecondsSinceEpoch;
    await api.command({
      'action': 'setAvailability',
      'windows': [
        {'start': when - 60000, 'end': when + 7200000},
      ],
    });
    final groupId = api.newId();
    await api.command({
      'action': 'createGroup',
      'groupId': groupId,
      'name': 'The shared table',
      'course': 'Demo CS',
      'capacity': 4,
    });
    await api.command({
      'action': 'proposeSession',
      'groupId': groupId,
      'sessionId': 'nativeSession',
      'title': 'A chapter of focus',
      'start': when,
      'end': when + 3600000,
      'participants': [user.uid],
    });
    await api.command({
      'action': 'acceptSession',
      'groupId': groupId,
      'sessionId': 'nativeSession',
      'revision': 0,
    });
    await db.collection('studyData/${user.uid}/tasks').doc('read').set({
      'title': 'Read one chapter',
      'minutes': 30,
      'priority': 2,
      'deadline': when + 86400000,
    });
    await tester.pumpWidget(
      app.FocusNFlowApp(
        service: FirebaseAccountService(auth),
        profileStore: profile,
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));
    tester.testTextInput.register();
    await binding.convertFlutterSurfaceToImage();
    final folder = Directory('${Directory.systemTemp.path}/workspace-evidence');
    await folder.create(recursive: true);
    debugPrint('FOCUS_EVIDENCE_DIR=${folder.path}');
    Future<void> capture(String name) async {
      debugPrint('CAPTURE_START=$name');
      await tester.pump(const Duration(milliseconds: 300));
      await File('${folder.path}/$name.png').writeAsBytes(
        await binding.takeScreenshot(name).timeout(const Duration(seconds: 20)),
      );
    }

    await capture('today');
    await tester.tap(find.byKey(const Key('tab-Rooms')));
    await tester.pump(const Duration(milliseconds: 700));
    await capture('rooms');
    await tester.tap(find.byKey(const Key('tab-Groups')));
    await tester.pump(const Duration(milliseconds: 700));
    await capture('groups');
    await tester.tap(find.byKey(const Key('all-screens')));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.tap(find.byKey(const Key('nav-Plan')));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Read one chapter'), findsOneWidget);
    await tester.ensureVisible(find.text('Compare study plans'));
    await tester.tap(find.text('Compare study plans'));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Suggested plan'), findsOneWidget);
    await capture('plan');
    await tester.tap(find.byKey(const Key('all-screens')));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.tap(find.byKey(const Key('nav-Focus')));
    await tester.pump(const Duration(milliseconds: 700));
    final focusDeadline = DateTime.now().add(const Duration(seconds: 30));
    while (find.text('Start together').evaluate().isEmpty &&
        DateTime.now().isBefore(focusDeadline)) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('A CHAPTER OF FOCUS'), findsOneWidget);
    expect(find.text('Start together'), findsOneWidget);
    await capture('focus');
    await tester.tap(find.byKey(const Key('tab-Profile')));
    await tester.pump(const Duration(milliseconds: 700));
    await capture('profile');
    await tester.ensureVisible(find.text('Study profile'));
    await tester.tap(find.text('Study profile'));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Demo reader'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('profile-name')),
      'Native profile saved',
    );
    await tester.ensureVisible(find.text('Save profile'));
    await tester.tap(find.text('Save profile'));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Profile saved.'), findsOneWidget);
    expect((await profile.read(user.uid))!.displayName, 'Native profile saved');
    await capture('profile-editor');
    AppServices.navigator.currentState!.pop();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.ensureVisible(find.text('My courses'));
    await tester.tap(find.text('My courses'));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.enterText(find.byType(TextFormField).at(0), 'CS DEMO');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Synthetic programming course',
    );
    await tester.tap(find.text('Add course'));
    await tester.pump(const Duration(seconds: 1));
    final savedCourses = await db
        .collection('studyData/${user.uid}/courses')
        .get(const GetOptions(source: Source.server));
    expect(savedCourses.docs.single['code'], 'CS DEMO');
    await tester.pump(const Duration(milliseconds: 500));
    final courseDeadline = DateTime.now().add(const Duration(seconds: 30));
    while (find.text('CS DEMO').evaluate().isEmpty &&
        DateTime.now().isBefore(courseDeadline)) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('CS DEMO'), findsOneWidget);
    await tester.ensureVisible(find.text('CS DEMO'));
    await tester.tap(find.text('CS DEMO'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.byType(TextFormField).at(1));
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Revised synthetic course',
    );
    await tester.tap(find.text('Save course'));
    await tester.pump(const Duration(seconds: 1));
    expect(
      (await savedCourses.docs.single.reference.get(
        const GetOptions(source: Source.server),
      ))['title'],
      'Revised synthetic course',
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.scrollUntilVisible(
      find.byIcon(Icons.delete_outline),
      180,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 20,
    );
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pump(const Duration(seconds: 1));
    expect(
      (await db
              .collection('studyData/${user.uid}/courses')
              .get(const GetOptions(source: Source.server)))
          .docs,
      isEmpty,
    );
    AppServices.navigator.currentState!.pop();
    await tester.pump(const Duration(milliseconds: 700));

    AppServices.navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => GroupPage(api: api, groupId: groupId),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));
    final timerDeadline = DateTime.now().add(const Duration(seconds: 30));
    while (find.text('Start together').evaluate().isEmpty &&
        DateTime.now().isBefore(timerDeadline)) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    final confirmedDeadline = DateTime.now().add(const Duration(seconds: 30));
    final startButton = find.ancestor(
      of: find.text('Start together'),
      matching: find.byType(FilledButton),
    );
    while (tester.widget<FilledButton>(startButton).onPressed == null &&
        DateTime.now().isBefore(confirmedDeadline)) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(tester.widget<FilledButton>(startButton).onPressed, isNotNull);
    await tester.ensureVisible(find.text('Start together'));
    await tester.tap(find.text('Start together'));
    await tester.pump(const Duration(seconds: 2));
    await tester.ensureVisible(find.text('Pause'));
    expect(find.text('Pause'), findsOneWidget);
    await capture('shared-timer');
    await tester.tap(find.text('Pause'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Resume'), findsOneWidget);
    final timer = await db
        .doc('groups/$groupId/timers/nativeSession')
        .get(const GetOptions(source: Source.server));
    expect(timer['phase'], 'paused');
    await tester.ensureVisible(find.byType(TextField).first);
    await tester.enterText(
      find.byType(TextField).first,
      'Native emulator message',
    );
    await tester.ensureVisible(find.text('Send message'));
    await tester.tap(find.text('Send message'));
    await tester.pump(const Duration(seconds: 2));
    expect(
      (await db.collection('groups/$groupId/messages').get())
          .docs
          .single['body'],
      'Native emulator message',
    );
    await auth.currentUser!.delete();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 700));
    await db.terminate();
    await firebase.delete();
  }, skip: !const bool.fromEnvironment('EMULATOR_WORKSPACE_TEST'));
}
