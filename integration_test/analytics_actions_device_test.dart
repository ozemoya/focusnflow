import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:focusnflow/main.dart' as app;
import 'package:focusnflow/app_services.dart';
import 'package:focusnflow/study/study_api.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'successful collaboration actions request standard Analytics events',
    (tester) async {
      final prefs = await SharedPreferences.getInstance();
      final priorNotifications = prefs.getBool('notifications');
      await prefs.setBool('notifications', false);
      final originalErrorHandler = FlutterError.onError;
      await app.main();
      FlutterError.onError = originalErrorHandler;
      expect(
        AppServices.emulatorMode && AppServices.liveServicesEnabled,
        isTrue,
      );
      final firebase = AppServices.app!,
          auth = AppServices.auth,
          db = AppServices.db;
      expect(firebase.options.projectId, 'demo-focusnflow');
      expect(
        auth.currentUser,
        isNull,
        reason: 'Preserve any existing local session.',
      );
      final previousDiagnostics = AppServices.diagnostics.value;
      final users = <User>[];
      final peers = <FirebaseApp>[];
      final suffix = DateTime.now().microsecondsSinceEpoch;
      Future<StudyApi> peer(String name) async {
        final peerApp = await Firebase.initializeApp(
          name: 'connected-$name-$suffix',
          options: firebase.options,
        );
        peers.add(peerApp);
        final peerAuth = FirebaseAuth.instanceFor(app: peerApp);
        await peerAuth.useAuthEmulator('10.0.2.2', 9099);
        final peerDb = FirebaseFirestore.instanceFor(app: peerApp);
        peerDb.useFirestoreEmulator('10.0.2.2', 8185);
        final functions = FirebaseFunctions.instanceFor(
          app: peerApp,
          region: 'us-east1',
        );
        functions.useFunctionsEmulator('10.0.2.2', 5001);
        final user = (await peerAuth.createUserWithEmailAndPassword(
          email: 'connected-$name-$suffix@example.invalid',
          password: 'Fictional-local-only-123!',
        )).user!;
        users.add(user);
        return StudyApi(peerDb, functions, user.uid);
      }

      try {
        final owner = (await auth.createUserWithEmailAndPassword(
          email: 'connected-owner-$suffix@example.invalid',
          password: 'Fictional-local-only-123!',
        )).user!;
        users.add(owner);
        await tester.pump(const Duration(seconds: 1));
        await AppServices.setDiagnostics(true);
        final functions = FirebaseFunctions.instanceFor(
          app: firebase,
          region: 'us-east1',
        );
        final api = StudyApi(db, functions, owner.uid), bob = await peer('bob');
        final groupId = api.newId();
        await tester.tap(find.byKey(const Key('tab-Groups')));
        await tester.pump(const Duration(milliseconds: 500));
        await api.command({
          'action': 'createGroup',
          'groupId': groupId,
          'name': 'Connected demo circle',
          'course': 'Demo CS',
          'capacity': 4,
        });
        await bob.command({'action': 'joinGroup', 'groupId': groupId});
        final start = DateTime.now()
            .add(const Duration(hours: 2))
            .millisecondsSinceEpoch;
        for (final actor in [api, bob]) {
          await actor.command({
            'action': 'setAvailability',
            'windows': [
              {'start': start - 60000, 'end': start + 7200000},
            ],
          });
        }
        await api.command({
          'action': 'proposeSession',
          'groupId': groupId,
          'sessionId': 'connected',
          'title': 'Synthetic study',
          'start': start,
          'end': start + 3600000,
          'participants': [owner.uid, bob.uid],
        });
        await api.command({
          'action': 'acceptSession',
          'groupId': groupId,
          'sessionId': 'connected',
          'revision': 0,
        });
        expect(AppServices.diagnostics.value, isTrue);
        debugPrint('ANALYTICS_REAL_ACTIONS_COMPLETED_BACKGROUND_FOR_UPLOAD');
        await Future<void>.delayed(const Duration(seconds: 60));
        debugPrint('ANALYTICS_REAL_ACTIONS_CHECK_FINISHED');
      } finally {
        if (priorNotifications == null) {
          await prefs.remove('notifications');
        } else {
          await prefs.setBool('notifications', priorNotifications);
        }
        if (!const bool.fromEnvironment('KEEP_DEMO_DIAGNOSTICS_ENABLED')) {
          await AppServices.setDiagnostics(previousDiagnostics);
        }
        for (final user in users.reversed) {
          await user.delete();
        }
        for (final peerApp in peers) {
          await peerApp.delete();
        }
        await tester.pumpWidget(const SizedBox());
      }
    },
    skip: !const bool.fromEnvironment('CONNECT_FREE_FIREBASE_SERVICES'),
  );
}
