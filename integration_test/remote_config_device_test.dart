import 'dart:io';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:focusnflow/main.dart' as app;
import 'package:focusnflow/app_services.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const enabled = bool.fromEnvironment('LIVE_REMOTE_CONFIG_DEVICE');
  const expected = bool.fromEnvironment('EXPECTED_HELPER');
  testWidgets('live remote helper toggle reaches Plan: $expected', (
    tester,
  ) async {
    await app.main();
    final auth = FirebaseAuth.instance;
    expect(auth.app.options.projectId, 'focusnflow-myles-eziz');
    expect(AppServices.emulatorMode, false);
    expect(
      auth.currentUser,
      isNull,
      reason: 'Do not replace a real signed-in session.',
    );
    User? probe;
    try {
      final suffix = DateTime.now().microsecondsSinceEpoch;
      final random = Random.secure();
      final password = List.generate(
        32,
        (_) => String.fromCharCode(65 + random.nextInt(26)),
      ).join();
      probe = (await auth.createUserWithEmailAndPassword(
        email: 'rc-$suffix@example.invalid',
        password: password,
      )).user!;
      await FirebaseRemoteConfig.instance.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 20),
          minimumFetchInterval: Duration.zero,
        ),
      );
      await AppServices.refreshConfig();
      expect(
        FirebaseRemoteConfig.instance.lastFetchStatus,
        RemoteConfigFetchStatus.success,
      );
      expect(AppServices.helperEnabled.value, expected);
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(const Key('all-screens')));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const Key('nav-Plan')));
      await tester.pump(const Duration(milliseconds: 700));
      final label = expected
          ? 'Compare study plans'
          : 'Build deadline-first plan';
      final until = DateTime.now().add(const Duration(seconds: 30));
      while (find.text(label).evaluate().isEmpty &&
          DateTime.now().isBefore(until)) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(find.text(label), findsOneWidget);
      await tester.ensureVisible(find.text(label));
      await binding.convertFlutterSurfaceToImage();
      await tester.pump(const Duration(milliseconds: 300));
      final directory = Directory('${Directory.systemTemp.path}/rc-evidence');
      await directory.create(recursive: true);
      await File('${directory.path}/helper-$expected.png').writeAsBytes(
        await binding
            .takeScreenshot('helper-$expected')
            .timeout(const Duration(seconds: 20)),
      );
      debugPrint(
        'REMOTE_CONFIG_VERIFIED=$expected live-fetch-success visible-label=$label',
      );
      debugPrint('RC_EVIDENCE_DIR=${directory.path}');
    } finally {
      if (probe != null) {
        expect(
          auth.currentUser?.uid,
          probe.uid,
          reason: 'Cleanup may delete only this test account.',
        );
        await probe.delete();
        expect(auth.currentUser, isNull);
        debugPrint('REMOTE_CONFIG_PROBE_ACCOUNT_REMOVED');
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 200));
    }
  }, skip: !enabled);
}
