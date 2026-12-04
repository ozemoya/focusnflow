import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'study_api.dart';

int timerRemaining(Map<String, dynamic> timer, int serverNow) {
  final elapsed = timer['phase'] == 'running'
      ? (serverNow - (timer['anchorMs'] as int)).clamp(0, 86400000)
      : 0;
  return ((timer['remainingMs'] as int) - elapsed).clamp(0, 7200000);
}

class SharedTimer extends StatefulWidget {
  const SharedTimer({
    super.key,
    required this.api,
    required this.groupId,
    required this.sessionId,
  });
  final StudyApi api;
  final String groupId, sessionId;
  @override
  State<SharedTimer> createState() => _SharedTimerState();
}

class _SharedTimerState extends State<SharedTimer> with WidgetsBindingObserver {
  late final stream = widget.api.db
      .doc('groups/${widget.groupId}/timers/${widget.sessionId}')
      .snapshots(includeMetadataChanges: true);
  Timer? tick;
  bool busy = false;
  int minutes = 25, offset = 0;
  String? error, operation, transition;
  bool clockVerified = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    syncClock();
  }

  Future<void> syncClock() async {
    final start = DateTime.now().millisecondsSinceEpoch;
    try {
      final result = await widget.api.functions
          .httpsCallable('serverClock')
          .call<Map<String, dynamic>>();
      if (mounted) {
        setState(() {
          offset =
              (result.data['serverNow'] as num).toInt() -
              ((DateTime.now().millisecondsSinceEpoch + start) ~/ 2);
          clockVerified = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => clockVerified = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      syncClock();
      widget.api.db
          .doc('groups/${widget.groupId}/timers/${widget.sessionId}')
          .get(const GetOptions(source: Source.server))
          .catchError(
            (Object _) => widget.api.db
                .doc('groups/${widget.groupId}/timers/${widget.sessionId}')
                .get(),
          );
    }
  }

  Future<void> command(String action, int revision) async {
    setState(() {
      busy = true;
      error = null;
      if (transition != action) operation = null;
      transition = action;
      operation ??= widget.api.newId();
    });
    try {
      final result = await widget.api.command({
        'action': 'timer',
        'groupId': widget.groupId,
        'sessionId': widget.sessionId,
        'transition': action,
        'minutes': minutes,
        'revision': revision,
        'operationId': operation,
      });
      if (mounted) {
        setState(() {
          operation = null;
          offset =
              (result['serverNow'] as num).toInt() -
              DateTime.now().millisecondsSinceEpoch;
          clockVerified = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is StudyFailure
              ? e.message
              : 'Timer action not confirmed. Retry after reconnecting.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    tick?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
    stream: stream,
    builder: (context, snap) {
      if (snap.hasError) {
        return const Text(
          'Timer unavailable. Check membership and connection.',
        );
      }
      if (!snap.hasData) return const LinearProgressIndicator();
      final timer = snap.data!.data(), cached = snap.data!.metadata.isFromCache;
      final phase = timer?['phase'] as String? ?? 'idle',
          revision = timer?['revision'] as int? ?? 0;
      final left = timer == null
          ? minutes * 60000
          : timerRemaining(
              timer,
              DateTime.now().millisecondsSinceEpoch + offset,
            );
      final seconds = (left / 1000).ceil();
      return Container(
        padding: const EdgeInsets.all(18),
        margin: const EdgeInsets.only(top: 12),
        decoration: BoxDecoration(
          color: const Color(0xff825345),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TimerReadout(
              seconds: seconds,
              phase: phase,
              hasTimer: timer != null,
              confirmed: !cached && clockVerified,
            ),
            if (cached || !clockVerified)
              const Text(
                'Unconfirmed clock/connection · reconnect to synchronize.',
                style: TextStyle(color: Colors.white),
              ),
            if (phase == 'idle' || left == 0)
              DropdownButtonFormField<int>(
                initialValue: minutes,
                dropdownColor: const Color(0xff825345),
                style: const TextStyle(color: Colors.white),
                items: [1, 25, 45, 60]
                    .map(
                      (n) => DropdownMenuItem(value: n, child: Text('$n min')),
                    )
                    .toList(),
                onChanged: busy ? null : (v) => setState(() => minutes = v!),
              ),
            if (error != null)
              Text(error!, style: const TextStyle(color: Colors.white)),
            Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  onPressed: busy || cached
                      ? null
                      : () => command(
                          phase == 'running' && left > 0
                              ? 'pause'
                              : phase == 'paused' && left > 0
                              ? 'resume'
                              : 'start',
                          revision,
                        ),
                  child: Text(
                    busy
                        ? 'Confirming…'
                        : phase == 'running' && left > 0
                        ? 'Pause'
                        : phase == 'paused' && left > 0
                        ? 'Resume'
                        : 'Start together',
                  ),
                ),
                TextButton(
                  onPressed: busy || cached || timer == null
                      ? null
                      : () => command('reset', revision),
                  child: const Text(
                    'Reset',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

/// Keeps completion prominent without treating cached/unknown time as confirmed.
class TimerReadout extends StatelessWidget {
  const TimerReadout({
    super.key,
    required this.seconds,
    required this.phase,
    required this.hasTimer,
    required this.confirmed,
  });
  final int seconds;
  final String phase;
  final bool hasTimer, confirmed;
  @override
  Widget build(BuildContext context) {
    final finished = seconds == 0 && hasTimer && phase != 'idle';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'FOCUS TIMER',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        Text(
          '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 56,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          semanticsLabel: '$seconds seconds remaining',
        ),
        if (finished)
          Semantics(
            liveRegion: true,
            child: Container(
              key: const Key('timer-finished'),
              margin: const EdgeInsets.symmetric(vertical: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xfffffdf6),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Icon(
                    confirmed ? Icons.check_circle : Icons.sync,
                    color: const Color(0xff285742),
                    size: 32,
                  ),
                  Text(
                    confirmed
                        ? 'Focus session finished'
                        : 'Confirm timer status',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xff285742),
                    ),
                  ),
                  Text(
                    confirmed
                        ? 'Take a break. Start together when everyone is ready.'
                        : 'Reconnect to check whether the session has finished.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xff302d29)),
                  ),
                ],
              ),
            ),
          )
        else
          Text(
            'Shared timer · $phase',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
      ],
    );
  }
}
