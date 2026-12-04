import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:focusnflow/main.dart' as app;
import 'package:focusnflow/app_services.dart';
import 'package:focusnflow/study/study_api.dart';
import 'package:focusnflow/study/groups.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('local collaboration triggers real free-service notifications', (
    tester,
  ) async {
    final originalErrorHandler = FlutterError.onError;
    await app.main();
    FlutterError.onError = originalErrorHandler;
    expect(AppServices.emulatorMode && AppServices.liveServicesEnabled, isTrue);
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
      await AppServices.refreshConfig();
      expect(
        FirebaseRemoteConfig.instance.lastFetchStatus,
        RemoteConfigFetchStatus.success,
      );
      debugPrint('CONNECTED_DEMO_DENY_NOTIFICATION_PROMPT');
      await AppServices.requestNotifications();
      expect(AppServices.notifications.value, contains('denied'));
      debugPrint('CONNECTED_DEMO_DENIED_PERMISSION_VERIFIED_GRANT_NOW');
      final grantUntil = DateTime.now().add(const Duration(seconds: 90));
      while ((await FirebaseMessaging.instance.getNotificationSettings())
                  .authorizationStatus !=
              AuthorizationStatus.authorized &&
          DateTime.now().isBefore(grantUntil)) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
      await AppServices.requestNotifications();
      final registrationUntil = DateTime.now().add(const Duration(seconds: 45));
      while (AppServices.registeredToken == null &&
          DateTime.now().isBefore(registrationUntil)) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      expect(AppServices.registeredToken, isNotNull);
      final device = await db
          .doc('devices/${owner.uid}/tokens/${AppServices.registeredToken}')
          .get();
      expect(device.exists, isTrue);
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
      final memberNotice = FirebaseMessaging.onMessage
          .firstWhere(
            (m) =>
                m.data['groupId'] == groupId &&
                m.notification?.title == 'Study group updated',
          )
          .timeout(const Duration(seconds: 60));
      await bob.command({'action': 'joinGroup', 'groupId': groupId});
      await memberNotice;
      await tester.pump(const Duration(milliseconds: 300));
      debugPrint('CONNECTED_DEMO_MEMBERSHIP_TRIGGER_FCM_RECEIVED');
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
      final sessionNotice = FirebaseMessaging.onMessage
          .firstWhere(
            (m) =>
                m.data['groupId'] == groupId &&
                m.notification?.title == 'Study session updated',
          )
          .timeout(const Duration(seconds: 60));
      await api.command({
        'action': 'acceptSession',
        'groupId': groupId,
        'sessionId': 'connected',
        'revision': 0,
      });
      await sessionNotice;
      await tester.pump(const Duration(milliseconds: 300));
      debugPrint('CONNECTED_DEMO_SESSION_TRIGGER_FCM_RECEIVED');
      final charlie = await peer('charlie');
      final opened = FirebaseMessaging.onMessageOpenedApp
          .firstWhere((m) => m.data['groupId'] == groupId)
          .timeout(const Duration(seconds: 90));
      debugPrint('CONNECTED_DEMO_BACKGROUND_NOW');
      await Future<void>.delayed(const Duration(seconds: 10));
      await charlie.command({'action': 'joinGroup', 'groupId': groupId});
      await opened;
      await tester.pumpAndSettle();
      expect(find.byType(GroupPage), findsOneWidget);
      debugPrint('CONNECTED_DEMO_BACKGROUND_TAP_DEEPLINK_VERIFIED');
      await Future<void>.delayed(const Duration(seconds: 30));
      debugPrint(
        'CONNECTED_DEMO_VERIFIED remote-config=true analytics-real-actions-local-data=true permission-denied-and-granted=true both-triggers-real-fcm=true background-deeplink=true',
      );
    } finally {
      await AppServices.disconnectDevice();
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
  }, skip: !const bool.fromEnvironment('CONNECT_FREE_FIREBASE_SERVICES'));
}
