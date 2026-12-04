import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/study/shared_timer.dart';

void main() {
  testWidgets(
    'completion is prominent only with confirmed clock and connection',
    (tester) async {
      Future<void> show(bool confirmed) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Container(
              color: const Color(0xff825345),
              child: TimerReadout(
                seconds: 0,
                phase: 'running',
                hasTimer: true,
                confirmed: confirmed,
              ),
            ),
          ),
        ),
      );
      await show(true);
      expect(find.text('Focus session finished'), findsOneWidget);
      expect(find.textContaining('Take a break'), findsOneWidget);
      await show(false);
      expect(find.text('Focus session finished'), findsNothing);
      expect(find.text('Confirm timer status'), findsOneWidget);
      expect(find.textContaining('Reconnect'), findsOneWidget);
    },
  );
}
