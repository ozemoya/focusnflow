import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'study/groups.dart';
import 'study/study_api.dart';

@pragma('vm:entry-point')
Future<void> backgroundMessage(RemoteMessage message) async {
  // Notification payloads are displayed by Android; opening is handled after startup.
}

class AppServices {
  static FirebaseApp? app;
  static FirebaseAuth get auth =>
      FirebaseAuth.instanceFor(app: app ?? Firebase.app());
  static FirebaseFirestore get db =>
      FirebaseFirestore.instanceFor(app: app ?? Firebase.app());
  static bool emulatorMode = const bool.fromEnvironment(
    'USE_FIREBASE_EMULATORS',
  );
  static bool get liveServicesEnabled =>
      !emulatorMode ||
      const bool.fromEnvironment('CONNECT_FREE_FIREBASE_SERVICES');
  static final navigator = GlobalKey<NavigatorState>();
  static final helperEnabled = ValueNotifier(true);
  static final configStatus = ValueNotifier('Using the local helper default.');
  static final notifications = ValueNotifier(
    'Notifications have not been requested.',
  );
  static final diagnostics = ValueNotifier(false);
  static final seen = <String>{};
  static final openedIds = <String>{};
  static StreamSubscription<String>? tokenUpdates;
  static StreamSubscription<User?>? accountUpdates;
  static StreamSubscription<RemoteMessage>? incoming, opened;
  static String? registeredUid, registeredToken;
  static Future<void> initialize() async {
    if (!liveServicesEnabled) {
      diagnostics.value = false;
      // A prior connected build may have persisted native collection consent.
      // Disable collection for this isolated mode without changing that preference.
      try {
        await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(false);
        await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
          false,
        );
      } catch (_) {
        // Optional native diagnostics must not block an isolated local launch.
      }
      configStatus.value = 'Local emulator build: helper default enabled.';
      notifications.value = 'Local emulator build: push delivery is disabled.';
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    diagnostics.value = prefs.getBool('diagnostics') ?? false;
    await setDiagnostics(diagnostics.value);
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      if (diagnostics.value) {
        FirebaseCrashlytics.instance.recordError(
          StateError('Flutter UI exception'),
          details.stack,
          fatal: true,
        );
      }
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      if (diagnostics.value) {
        FirebaseCrashlytics.instance.recordError(
          StateError('Unhandled application error'),
          stack,
          fatal: true,
        );
      }
      return false;
    };
    await FirebaseRemoteConfig.instance.setDefaults({
      'study_helper_enabled': true,
    });
    await FirebaseRemoteConfig.instance.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 8),
        minimumFetchInterval: const Duration(minutes: 5),
      ),
    );
    unawaited(refreshConfig());
    FirebaseMessaging.onBackgroundMessage(backgroundMessage);
    incoming = FirebaseMessaging.onMessage.listen((m) {
      final id = m.data['eventId'] ?? m.messageId ?? '';
      if (id.isEmpty || !seen.add(id)) return;
      if (seen.length > 100) seen.remove(seen.first);
      final context = navigator.currentContext;
      if (context != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              m.notification?.title ?? 'Your study circle was updated.',
            ),
            action: SnackBarAction(
              label: 'Open',
              onPressed: () => openMessage(m),
            ),
          ),
        );
      }
    });
    opened = FirebaseMessaging.onMessageOpenedApp.listen(openMessage);
    accountUpdates = auth.authStateChanges().listen((user) async {
      if (registeredUid != null && registeredUid != user?.uid) {
        navigator.currentState?.popUntil((route) => route.isFirst);
        seen.clear();
        openedIds.clear();
      }
      registeredUid = user?.uid;
      registeredToken = null;
      if (user != null && prefs.getBool('notifications') == true) {
        unawaited(requestNotifications());
      }
    });
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => openMessage(initial));
    }
  }

  static Future<void> refreshConfig() async {
    if (!liveServicesEnabled) return;
    try {
      await FirebaseRemoteConfig.instance.fetchAndActivate();
      helperEnabled.value = FirebaseRemoteConfig.instance.getBool(
        'study_helper_enabled',
      );
      configStatus.value =
          'Fetched helper setting: ${helperEnabled.value ? 'suggested + baseline' : 'deadline-first only'}.';
    } catch (_) {
      helperEnabled.value = FirebaseRemoteConfig.instance.getBool(
        'study_helper_enabled',
      );
      configStatus.value =
          'Fetch unavailable. Using the activated/default helper setting.';
    }
  }

  static Future<void> setDiagnostics(bool enabled) async {
    if (!liveServicesEnabled) {
      diagnostics.value = false;
      return;
    }
    diagnostics.value = enabled;
    await (await SharedPreferences.getInstance()).setBool(
      'diagnostics',
      enabled,
    );
    await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(enabled);
    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(enabled);
  }

  static Future<void> event(String name) async {
    if (!liveServicesEnabled || !diagnostics.value) return;
    try {
      await FirebaseAnalytics.instance.logEvent(
        name: name,
        parameters: emulatorMode ? {'data_source': 'local_demo'} : null,
      );
    } catch (_) {}
  }

  static Future<void>? notificationRequest;
  static Future<void> requestNotifications() => notificationRequest ??=
      requestNotificationsOnce().whenComplete(() => notificationRequest = null);

  static Future<void> requestNotificationsOnce() async {
    if (!liveServicesEnabled) return;
    try {
      final settings = await FirebaseMessaging.instance.requestPermission();
      final allowed =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
      await (await SharedPreferences.getInstance()).setBool(
        'notifications',
        allowed,
      );
      if (!allowed) {
        notifications.value =
            'Permission denied. Updates remain in your in-app inbox.';
        return;
      }
      final user = auth.currentUser;
      if (user == null) {
        notifications.value = 'Sign in before registering this device.';
        return;
      }
      tokenUpdates ??= FirebaseMessaging.instance.onRegistered.listen((
        token,
      ) async {
        final uid = auth.currentUser?.uid;
        if (uid != null) {
          try {
            await saveToken(uid, token);
            notifications.value = 'Device registered for group updates.';
          } catch (_) {
            notifications.value =
                'Device token could not be saved. Retry notification setup.';
          }
        }
      });
      notifications.value = 'Permission granted. Registering this device…';
      await FirebaseMessaging.instance.register();
      // Public, generic study notices only. Private group messages use direct
      // delivery plus membership checks, never a guessable group topic.
      await FirebaseMessaging.instance.subscribeToTopic('study_announcements');
    } catch (_) {
      notifications.value =
          'Notification setup unavailable. Your in-app inbox still works.';
    }
  }

  static Future<void> disconnectDevice() async {
    if (!liveServicesEnabled) return;
    try {
      await FirebaseMessaging.instance
          .unsubscribeFromTopic('study_announcements')
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
    try {
      if (registeredUid != null && registeredToken != null) {
        await db
            .doc('devices/$registeredUid/tokens/$registeredToken')
            .delete()
            .timeout(const Duration(seconds: 5));
      }
    } catch (_) {}
    try {
      await FirebaseMessaging.instance.unregister().timeout(
        const Duration(seconds: 5),
      );
    } catch (_) {}
    registeredToken = null;
  }

  static Future<void> saveToken(String uid, String token) async {
    final id = sha256.convert(utf8.encode(token)).toString();
    await db.doc('devices/$uid/tokens/$id').set({
      'token': token,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    registeredUid = uid;
    registeredToken = id;
  }

  static void openMessage(RemoteMessage message) {
    final uid = auth.currentUser?.uid, group = message.data['groupId'];
    if (uid == null ||
        group == null ||
        !RegExp(r'^[a-zA-Z0-9_-]{1,100}$').hasMatch(group)) {
      return;
    }
    final state = navigator.currentState;
    if (state == null) return;
    final id = message.data['eventId'] ?? message.messageId ?? '';
    if (id.isNotEmpty && !openedIds.add(id)) return;
    if (openedIds.length > 100) openedIds.remove(openedIds.first);
    state.push(
      MaterialPageRoute<void>(
        builder: (_) => GroupPage(
          api: StudyApi(
            db,
            FirebaseFunctions.instanceFor(app: app, region: 'us-east1'),
            uid,
          ),
          groupId: group,
        ),
      ),
    );
  }
}

class ServiceSettings extends StatelessWidget {
  const ServiceSettings({super.key, required this.uid});
  final String uid;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings & updates')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: AppServices.diagnostics,
          builder: (context, enabled, _) => SwitchListTile(
            title: const Text('Share app diagnostics'),
            subtitle: const Text(
              'Optional feature events and crash reports. Task and message text is excluded.',
            ),
            value: enabled,
            onChanged: AppServices.liveServicesEnabled
                ? AppServices.setDiagnostics
                : null,
          ),
        ),
        OutlinedButton(
          onPressed: AppServices.liveServicesEnabled
              ? AppServices.requestNotifications
              : null,
          child: const Text('Enable group notifications'),
        ),
        ValueListenableBuilder<String>(
          valueListenable: AppServices.notifications,
          builder: (_, text, _) => Text(text),
        ),
        const Divider(),
        OutlinedButton(
          onPressed: AppServices.liveServicesEnabled
              ? AppServices.refreshConfig
              : null,
          child: const Text('Refresh helper settings'),
        ),
        ValueListenableBuilder<String>(
          valueListenable: AppServices.configStatus,
          builder: (_, text, _) => Text(text),
        ),
        if (kDebugMode && const bool.fromEnvironment('ENABLE_TEST_CRASH'))
          TextButton(
            onPressed: () => FirebaseCrashlytics.instance.crash(),
            child: const Text('Development test crash'),
          ),
        const Divider(),
        Text('Your inbox', style: Theme.of(context).textTheme.titleLarge),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: AppServices.db
              .collection('inboxes/$uid/items')
              .orderBy('createdAt', descending: true)
              .limit(30)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text('Inbox unavailable. Sign in and reconnect.');
            }
            if (!snapshot.hasData) return const LinearProgressIndicator();
            if (snapshot.data!.docs.isEmpty) {
              return const Text('No updates yet.');
            }
            return Column(
              children: snapshot.data!.docs
                  .map(
                    (d) => ListTile(
                      title: Text(d['title'] as String),
                      subtitle: Text(d['body'] as String),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    ),
  );
}
