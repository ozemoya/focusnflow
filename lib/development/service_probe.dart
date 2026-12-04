// Dedicated, explicitly opted-in debug entry point. Never the normal app target.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_services.dart';
import '../firebase_options.dart';
import '../main.dart' as app;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kDebugMode ||
      !const bool.fromEnvironment('VERIFY_LIVE_SERVICES') ||
      const bool.fromEnvironment('USE_FIREBASE_EMULATORS')) {
    throw StateError(
      'Service verification requires an explicitly opted-in live debug build.',
    );
  }
  final firebase = await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  if (firebase.options.projectId != 'focusnflow-myles-eziz' ||
      FirebaseAuth.instance.currentUser != null) {
    throw StateError(
      'Use only the dedicated project and a signed-out installation.',
    );
  }
  AppServices.app = firebase;
  final prefs = await SharedPreferences.getInstance();
  final crash = FirebaseCrashlytics.instance;
  if (prefs.getBool('serviceProbePendingCrash') == true) {
    final observed = await crash.didCrashOnPreviousExecution();
    await crash.sendUnsentReports();
    await AppServices.setDiagnostics(
      prefs.getBool('serviceProbePreviousDiagnostics') ?? false,
    );
    await prefs.remove('serviceProbePendingCrash');
    await prefs.remove('serviceProbePreviousDiagnostics');
    debugPrint(
      'SERVICE_PROBE_RESTART previousNativeCrash=$observed reportsRequested=true diagnosticsRestored=true',
    );
    await app.main();
    return;
  }
  final previous = prefs.getBool('diagnostics') ?? false;
  await AppServices.initialize();
  await AppServices.setDiagnostics(true);
  runApp(
    MaterialApp(
      navigatorKey: AppServices.navigator,
      home: const Scaffold(
        body: Center(child: Text('Development service verification')),
      ),
    ),
  );
  await FirebaseAnalytics.instance.logEvent(
    name: 'diagnostics_probe',
    parameters: {'source': 'development_verification'},
  );
  await crash.setCustomKey('verification', 'focusnflow-development-probe');
  await crash.log(
    'Explicit development service verification with no account data.',
  );
  debugPrint('SERVICE_PROBE_EVENT_REQUESTED diagnostics_probe');
  if (const bool.fromEnvironment('VERIFY_FCM')) await verifyMessaging();
  if (const bool.fromEnvironment('FORCE_TEST_CRASH')) {
    await prefs.setBool('serviceProbePreviousDiagnostics', previous);
    await prefs.setBool('serviceProbePendingCrash', true);
    await Future<void>.delayed(const Duration(seconds: 3));
    debugPrint('SERVICE_PROBE_FORCING_NATIVE_CRASH');
    crash.crash();
  } else {
    await AppServices.setDiagnostics(previous);
    await app.main();
  }
}

Future<void> verifyMessaging() async {
  final messaging = FirebaseMessaging.instance;
  final file = File('${Directory.systemTemp.path}/focusnflow-fcm-probe.json');
  final topic = 'focusnflow_probe_${DateTime.now().microsecondsSinceEpoch}';
  StreamSubscription<RemoteMessage>? messages;
  try {
    final permission = await messaging.requestPermission();
    if (permission.authorizationStatus != AuthorizationStatus.authorized) {
      debugPrint('SERVICE_PROBE_FCM_PERMISSION_DENIED');
      return;
    }
    final registered = messaging.onRegistered.first.timeout(
      const Duration(seconds: 45),
    );
    await messaging.register();
    final fid = await registered;
    await messaging.subscribeToTopic(topic);
    final stages = <String>{};
    final received = Completer<void>();
    messages = FirebaseMessaging.onMessage.listen((message) {
      if (message.data['verification'] != 'FocusNFlowDevelopmentProbe') return;
      final stage = message.data['stage'];
      if (stage == 'direct' || stage == 'topic') {
        stages.add(stage!);
        debugPrint('SERVICE_PROBE_FCM_RECEIVED=$stage');
        if (stages.length == 2 && !received.isCompleted) received.complete();
      }
    });
    await file.writeAsString(
      jsonEncode({
        'project': 'focusnflow-myles-eziz',
        'fid': fid,
        'topic': topic,
      }),
    );
    debugPrint('SERVICE_PROBE_FCM_READY privateFile=${file.path}');
    await received.future.timeout(const Duration(minutes: 2));
    debugPrint('SERVICE_PROBE_FCM_DIRECT_AND_TOPIC_VERIFIED');
  } catch (error) {
    debugPrint(
      'SERVICE_PROBE_FCM_FAILED=${error is FirebaseException ? error.code : error.runtimeType}',
    );
  } finally {
    await messages?.cancel();
    try {
      await messaging.unsubscribeFromTopic(topic);
    } catch (_) {}
    try {
      await messaging.unregister();
    } catch (_) {}
    if (await file.exists()) await file.delete();
  }
}
