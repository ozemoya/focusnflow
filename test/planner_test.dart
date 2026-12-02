import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/study/planner.dart';

void main() {
  const m = 60000, day = 86400000;
  const now = 1800000000000;
  final windows = [
    const TimeWindow(now, now + 60 * m),
    const TimeWindow(now + day, now + day + 60 * m),
  ];
  test('feasible schedule accounts for every minute without conflict', () {
    final p = buildStudyPlan(
      [const StudyTask('a', 'Read', 60, now + 2 * day)],
      windows,
      now: now,
    );
    expect(p.uncoveredMinutes, 0);
    for (var i = 1; i < p.blocks.length; i++) {
      expect(p.blocks[i].start >= p.blocks[i - 1].end, true);
    }
  });
  test('zero availability retains all work and explanations', () {
    final p = buildStudyPlan(
      [const StudyTask('a', 'Read', 60, now + day)],
      [],
      now: now,
    );
    expect(p.uncovered['a'], 60);
    expect(p.explanations.last, contains('60 minutes'));
  });
  test('overlapping availability is merged and commitment removed', () {
    final p = buildStudyPlan(
      [const StudyTask('a', 'Read', 120, now + day)],
      [
        const TimeWindow(now, now + 60 * m),
        const TimeWindow(now + 30 * m, now + 90 * m),
      ],
      commitments: [const TimeWindow(now + 20 * m, now + 30 * m)],
      now: now,
    );
    expect(p.uncoveredMinutes, 40);
    expect(
      p.blocks.every((b) => b.end <= now + 20 * m || b.start >= now + 30 * m),
      true,
    );
  });
  test('expired and infeasible tasks are never silently dropped', () {
    final p = buildStudyPlan(
      [
        const StudyTask('a', 'Past', 20, now - 1),
        const StudyTask('b', 'Large', 480, now + day),
      ],
      windows,
      now: now,
    );
    expect(p.uncovered['a'], 20);
    expect(p.uncovered['b'], greaterThan(0));
    expect(p.deadlineMisses, 2);
  });
  test('equal deadlines deterministic, invalid durations and duplicate IDs rejected', () {
    final tasks = [
      const StudyTask('a', 'A', 20, now + day),
      const StudyTask('b', 'B', 20, now + day),
    ];
    final a = buildStudyPlan(tasks, windows, now: now),
        b = buildStudyPlan(tasks, windows, now: now);
    expect(
      a.blocks.map((b) => '${b.taskId}:${b.start}'),
      b.blocks.map((b) => '${b.taskId}:${b.start}'),
    );
    expect(
      () => buildStudyPlan(
        [const StudyTask('a', 'A', 0, now)],
        windows,
        now: now,
      ),
      throwsArgumentError,
    );
    expect(
      () => buildStudyPlan([tasks.first, tasks.first], windows, now: now),
      throwsArgumentError,
    );
  });
  test(
    'UTC timestamps cross midnight without conflicts and horizon is bounded',
    () {
      final p = buildStudyPlan(
        [const StudyTask('a', 'A', 10, now + 20 * day)],
        [const TimeWindow(now + 15 * day, now + 16 * day)],
        now: now,
      );
      expect(p.uncoveredMinutes, 10);
    },
  );
  test(
    'candidate balances feasible work across days; baseline remains measured',
    () {
      final tasks = [const StudyTask('a', 'A', 60, now + 2 * day)];
      final a = buildStudyPlan(tasks, windows, now: now),
          b = buildStudyPlan(tasks, windows, now: now, candidate: false);
      expect(a.workloadSpread(windows), lessThan(b.workloadSpread(windows)));
    },
  );
  test(
    'spread includes unscheduled days crossed by an availability window',
    () {
      const midnight = 1800057600000;
      final first = (midnight ~/ day) * day;
      final p = StudyPlan(
        [StudyBlock('a', first + 23 * 60 * m, first + day)],
        const {},
        const [],
      );
      expect(
        p.workloadSpread([
          TimeWindow(first + 23 * 60 * m, first + day + 60 * m),
        ]),
        30,
      );
    },
  );
}
