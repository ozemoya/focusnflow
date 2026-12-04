import 'dart:io';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:focusnflow/main.dart' as app;
import 'package:focusnflow/app_services.dart';
import 'package:focusnflow/study/study_api.dart';
import 'package:focusnflow/study/shared_timer.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('peer feedback: clear availability and actual timer finish', (
    tester,
  ) async {
    final previousHandler = FlutterError.onError;
    await app.main();
    FlutterError.onError = previousHandler;
    expect(AppServices.emulatorMode, isTrue);
    final auth = AppServices.auth;
    expect(auth.currentUser, isNull, reason: 'Preserve existing sessions.');
    final suffix = DateTime.now().microsecondsSinceEpoch;
    final user = (await auth.createUserWithEmailAndPassword(
      email: 'feedback-$suffix@example.invalid',
      password: 'Fictional-local-only-123!',
    )).user!;
    Future<void> waitFor(Finder finder, {int seconds = 30}) async {
      final until = DateTime.now().add(Duration(seconds: seconds));
      while (finder.evaluate().isEmpty && DateTime.now().isBefore(until)) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(finder, findsOneWidget);
    }

    try {
      await waitFor(find.text('LOCAL DEMONSTRATION'));
      await tester.tap(find.byKey(const Key('tab-Rooms')));
      await waitFor(find.textContaining('Reports older than 5 minutes'));
      debugPrint('PEER_FEEDBACK_AVAILABILITY_EXPLANATION_VERIFIED');
      final api = StudyApi(
        AppServices.db,
        FirebaseFunctions.instanceFor(app: AppServices.app, region: 'us-east1'),
        user.uid,
      );
      final group = api.newId(),
          start = DateTime.now()
              .add(const Duration(hours: 2))
              .millisecondsSinceEpoch;
      await api.command({
        'action': 'createGroup',
        'groupId': group,
        'name': 'Feedback retest circle',
        'course': 'Demo CS',
        'capacity': 3,
      });
      await api.command({
        'action': 'setAvailability',
        'windows': [
          {'start': start - 60000, 'end': start + 7200000},
        ],
      });
      await api.command({
        'action': 'proposeSession',
        'groupId': group,
        'sessionId': 'feedback',
        'title': 'One-minute timer check',
        'start': start,
        'end': start + 3600000,
        'participants': [user.uid],
      });
      await api.command({
        'action': 'acceptSession',
        'groupId': group,
        'sessionId': 'feedback',
        'revision': 0,
      });
      await api.command({
        'action': 'timer',
        'groupId': group,
        'sessionId': 'feedback',
        'transition': 'start',
        'minutes': 1,
        'revision': 0,
        'operationId': api.newId(),
      });
      AppServices.navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Feedback retest')),
            body: SingleChildScrollView(
              child: SharedTimer(
                api: api,
                groupId: group,
                sessionId: 'feedback',
              ),
            ),
          ),
        ),
      );
      await waitFor(find.text('FOCUS TIMER'));
      await waitFor(find.text('Focus session finished'), seconds: 75);
      expect(
        find.text('Take a break. Start together when everyone is ready.'),
        findsOneWidget,
      );
      await binding.convertFlutterSurfaceToImage();
      await tester.pump(const Duration(milliseconds: 300));
      final directory = Directory(
        '${Directory.systemTemp.path}/feedback-evidence',
      );
      await directory.create(recursive: true);
      await File('${directory.path}/timer-finished.png')
          .writeAsBytes(await binding.takeScreenshot('timer-finished'));
      debugPrint('PEER_FEEDBACK_REAL_ONE_MINUTE_COMPLETION_VERIFIED');
    } finally {
      await user.delete();
      await tester.pumpWidget(const SizedBox());
    }
  }, skip: !const bool.fromEnvironment('USE_FIREBASE_EMULATORS'));
}
