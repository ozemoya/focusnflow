import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:focusnflow/main.dart' as app;
import 'package:focusnflow/app_services.dart';
import 'package:focusnflow/study/study_api.dart';
import 'package:focusnflow/study/groups.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('actual demo entry point uses only local Firebase services', (
    tester,
  ) async {
    await app.main();
    expect(AppServices.emulatorMode, isTrue);
    final firebase = AppServices.app!;
    expect(firebase.name, 'focusnflow-demo');
    expect(firebase.options.projectId, 'demo-focusnflow');
    final auth = AppServices.auth;
    expect(
      auth.currentUser,
      isNull,
      reason: 'Preserve any existing demo session.',
    );
    tester.testTextInput.register();
    Future<void> waitFor(Finder finder) async {
      final until = DateTime.now().add(const Duration(seconds: 30));
      while (finder.evaluate().isEmpty && DateTime.now().isBefore(until)) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(finder, findsOneWidget);
    }

    await waitFor(find.text('Sign in to continue'));
    final button = find.widgetWithText(FilledButton, 'Sign in to continue');
    final readyUntil = DateTime.now().add(const Duration(seconds: 30));
    while (tester.widget<FilledButton>(button).onPressed == null &&
        DateTime.now().isBefore(readyUntil)) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
    await tester.tap(find.text('Sign in to continue'));
    await waitFor(find.text('Create an email account'));
    expect(find.text('Continue with Google'), findsNothing);
    await tester.tap(find.text('Create an email account'));
    await tester.pump(const Duration(milliseconds: 300));
    final suffix = DateTime.now().microsecondsSinceEpoch;
    final email = 'demo-device-$suffix@example.invalid';
    const password = 'Fictional-local-only-123!';
    User? probe;
    try {
      await tester.enterText(find.byKey(const Key('account-email')), email);
      await tester.enterText(
        find.byKey(const Key('account-password')),
        password,
      );
      await tester.enterText(find.byType(TextFormField).last, password);
      await tester.ensureVisible(find.text('Create account'));
      await tester.tap(find.text('Create account'));
      await waitFor(find.text('LOCAL DEMONSTRATION'));
      probe = auth.currentUser!;
      expect(probe.email, email);
      final functions = FirebaseFunctions.instanceFor(
        app: firebase,
        region: 'us-east1',
      );
      final api = StudyApi(AppServices.db, functions, probe.uid);
      final groupId = api.newId();
      await api.command({
        'action': 'createGroup',
        'groupId': groupId,
        'name': 'No billing circle',
        'course': 'Demo CS',
        'capacity': 3,
      });
      await api.command({
        'action': 'sendMessage',
        'groupId': groupId,
        'messageId': 'native-demo',
        'body': 'Local demo message',
      });
      final group = await AppServices.db.doc('groups/$groupId').get();
      expect(group.data()!['memberIds'], contains(probe.uid));
      final message = RemoteMessage(
        data: {'groupId': groupId, 'eventId': 'local-open-$suffix'},
      );
      AppServices.openMessage(message);
      await waitFor(find.byType(GroupPage));
      AppServices.openMessage(message);
      await tester.pump(const Duration(milliseconds: 300));
      AppServices.navigator.currentState!.pop();
      await tester.pumpAndSettle();
      expect(
        find.byType(GroupPage),
        findsNothing,
        reason: 'A duplicate handled event must not add a second route.',
      );
      final image = FirebaseStorage.instanceFor(app: firebase)
          .ref('groupImages/$groupId/${probe.uid}/local.png');
      final bytes = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);
      await image.putData(bytes, SettableMetadata(contentType: 'image/png'));
      expect(await image.getData(1024), bytes);
      await image.delete();
      await AppServices.setDiagnostics(true);
      expect(AppServices.diagnostics.value, isFalse);
      await AppServices.requestNotifications();
      expect(AppServices.notifications.value, contains('disabled'));
      AppServices.navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => ServiceSettings(uid: probe!.uid),
        ),
      );
      await tester.pump(const Duration(milliseconds: 700));
      await waitFor(find.text('No updates yet.'));
      expect(tester.takeException(), isNull);
      await binding.convertFlutterSurfaceToImage();
      await tester.pump(const Duration(milliseconds: 300));
      final directory = Directory(
        '${Directory.systemTemp.path}/local-demo-evidence',
      );
      await directory.create(recursive: true);
      await File('${directory.path}/settings.png')
          .writeAsBytes(await binding.takeScreenshot('settings'));
      debugPrint(
        'LOCAL_DEMO_VERIFIED project=demo-focusnflow email-ui=true callable=true storage=true cloud-controls-disabled=true',
      );
      debugPrint('LOCAL_DEMO_EVIDENCE_DIR=${directory.path}');
    } finally {
      // Delete only the uniquely generated fictional local account.
      final current = auth.currentUser;
      if (current != null && current.email == email) await current.delete();
      await tester.pumpWidget(const SizedBox());
    }
  }, skip: !const bool.fromEnvironment('USE_FIREBASE_EMULATORS'));
}
