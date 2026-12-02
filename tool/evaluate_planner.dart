import 'dart:convert';
import 'dart:io';

import 'package:focusnflow/study/planner.dart';

void main() {
  const m = 60000, d = 86400000;
  final now = DateTime.utc(2026, 12, 2, 12).millisecondsSinceEpoch;
  StudyTask task(String id, int minutes, int deadline, [int priority = 2]) =>
      StudyTask(id, 'Synthetic $id', minutes, deadline, priority: priority);
  final normal = [
    TimeWindow(now, now + 120 * m),
    TimeWindow(now + d, now + d + 120 * m),
  ];
  final cases = <Map<String, dynamic>>[
    {
      'name': 'feasible',
      'tasks': [task('a', 60, now + 2 * d), task('b', 30, now + d)],
      'windows': normal,
    },
    {
      'name': 'tight deadlines',
      'tasks': [task('a', 60, now + 30 * m), task('b', 30, now + 60 * m)],
      'windows': normal,
    },
    {
      'name': 'zero availability',
      'tasks': [task('a', 60, now + d)],
      'windows': <TimeWindow>[],
    },
    {
      'name': 'overlapping windows',
      'tasks': [task('a', 180, now + d)],
      'windows': [
        TimeWindow(now, now + 90 * m),
        TimeWindow(now + 30 * m, now + 120 * m),
      ],
    },
    {
      'name': 'oversized task',
      'tasks': [task('a', 480, now + d)],
      'windows': normal,
    },
    {
      'name': 'equal deadlines',
      'tasks': [task('a', 60, now + 2 * d, 1), task('b', 60, now + 2 * d, 3)],
      'windows': [TimeWindow(now, now+60*m),TimeWindow(now+d, now+d+60*m)],
    },
    {
      'name': 'expired deadline',
      'tasks': [task('a', 30, now - 1), task('b', 30, now + d)],
      'windows': normal,
    },
    {
      'name': 'missing duration',
      'tasks': [task('a', 0, now + d)],
      'windows': normal,
      'invalid': true,
    },
    {
      'name': 'UTC midnight boundary',
      'tasks': [task('a', 60, now + d)],
      'windows': [TimeWindow(now + 11 * 60 * m, now + 13 * 60 * m)],
    },
    {
      'name': 'accepted commitment',
      'tasks': [task('a', 120, now + d)],
      'windows': normal,
      'commitments': [TimeWindow(now + 30 * m, now + 90 * m)],
    },
    {
      'name': 'workload imbalance',
      'tasks': [task('a', 120, now + 2 * d)],
      'windows': normal,
    },
    {
      'name': 'infeasible total demand',
      'tasks': [task('a', 240, now + d), task('b', 240, now + 2 * d)],
      'windows': normal,
    },
  ];
  final results = <Map<String, dynamic>>[];
  for (final c in cases) {
    final tasks = c['tasks'] as List<StudyTask>,
        windows = c['windows'] as List<TimeWindow>;
    final commitments = c['commitments'] as List<TimeWindow>? ?? [];
    final result = <String, dynamic>{'scenario': c['name']};
    for (final candidate in [false, true]) {
      final label = candidate ? 'candidate' : 'baseline';
      try {
        final p = buildStudyPlan(
          tasks,
          windows,
          commitments: commitments,
          now: now,
          candidate: candidate,
        );
        if (c['invalid'] == true) {
          throw StateError('Invalid input unexpectedly accepted.');
        }
        var conflicts = 0;
        for (var i = 0; i < p.blocks.length; i++) {
          final b = p.blocks[i];
          final t = tasks.firstWhere((t) => t.id == b.taskId);
          if (b.end > t.deadline ||
              b.start < now ||
              commitments.any((w) => b.start < w.end && w.start < b.end)) {
            conflicts++;
          }
          if (i > 0 && b.start < p.blocks[i - 1].end) conflicts++;
        }
        for (final t in tasks) {
          final allocated = p.blocks
              .where((b) => b.taskId == t.id)
              .fold(0, (sum, b) => sum + (b.end - b.start) ~/ m);
          if (allocated + p.uncovered[t.id]! != t.minutes) {
            throw StateError('Silent task loss.');
          }
        }
        if (conflicts != 0) throw StateError('Constraint violation.');
        result[label] = {
          'conflicts': conflicts,
          'incompleteTasks': p.deadlineMisses,
          'uncoveredMinutes': p.uncoveredMinutes,
          'dailySpreadMinutes': double.parse(
            p.workloadSpread(windows).toStringAsFixed(2),
          ),
          'blocks': p.blocks.length,
        };
      } on ArgumentError {
        if (c['invalid'] != true) rethrow;
        result[label] = {'invalidInputRejected': true};
      }
    }
    results.add(result);
  }
  final report = {
    'dataset': '12 fixed synthetic scenarios; no student or peer data',
    'clockUtc': DateTime.fromMillisecondsSinceEpoch(
      now,
      isUtc: true,
    ).toIso8601String(),
    'meaning': 'Incomplete tasks have uncovered work before their deadlines; spread includes days with available windows. No superiority is assumed.',
    'results': results,
  };
  File('docs/Planner_Evaluation.json').writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(report)}\n',
  );
  stdout.writeln(
    '12 scenarios evaluated against both algorithms; hard constraints and minute conservation checked.',
  );
}
