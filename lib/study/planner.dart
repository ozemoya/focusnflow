import 'dart:math';

class StudyTask {
  const StudyTask(
    this.id,
    this.title,
    this.minutes,
    this.deadline, {
    this.priority = 2,
  });
  final String id, title;
  final int minutes, deadline, priority;
}

class TimeWindow {
  const TimeWindow(this.start, this.end);
  final int start, end;
}

class StudyBlock {
  const StudyBlock(this.taskId, this.start, this.end);
  final String taskId;
  final int start, end;
}

class StudyPlan {
  const StudyPlan(this.blocks, this.uncovered, this.explanations);
  final List<StudyBlock> blocks;
  final Map<String, int> uncovered;
  final List<String> explanations;
  int get uncoveredMinutes => uncovered.values.fold(0, (a, b) => a + b);
  int get deadlineMisses => uncovered.values.where((n) => n > 0).length;
  double workloadSpread(List<TimeWindow> windows) {
    if (windows.any((w) => w.end <= w.start || w.end - w.start > 86400000)) {
      throw ArgumentError('Use free-time windows of at most 24 hours.');
    }
    final days = <int, int>{};
    for (final window in windows) {
      for (
        var day = window.start ~/ 86400000;
        day <= (window.end - 1) ~/ 86400000;
        day++
      ) {
        days[day] = 0;
      }
    }
    for (final b in blocks) {
      final day = b.start ~/ 86400000;
      days[day] = (days[day] ?? 0) + (b.end - b.start) ~/ 60000;
    }
    if (days.isEmpty) return 0;
    final mean = days.values.fold(0, (a, b) => a + b) / days.length;
    return sqrt(
      days.values.fold(0.0, (a, b) => a + pow(b - mean, 2)) / days.length,
    );
  }
}

StudyPlan buildStudyPlan(
  List<StudyTask> tasks,
  List<TimeWindow> windows, {
  List<TimeWindow> commitments = const [],
  bool candidate = true,
  required int now,
}) {
  if (tasks.length > 50 || windows.length > 28 || commitments.length > 100) {
    throw ArgumentError(
      'Use at most 50 tasks, 28 windows and 100 commitments.',
    );
  }
  if (tasks.map((t) => t.id).toSet().length != tasks.length ||
      tasks.any(
        (t) =>
            t.id.isEmpty ||
            t.title.trim().isEmpty ||
            t.minutes < 1 ||
            t.minutes > 480 ||
            t.priority < 1 ||
            t.priority > 3,
      )) {
    throw ArgumentError(
      'Every task needs a unique ID, title, 1–480 minutes and priority 1–3.',
    );
  }
  if ([...windows, ...commitments].any((w) => w.end <= w.start)) {
    throw ArgumentError('Each interval must end after it starts.');
  }
  if (windows.any((w) => w.end - w.start > 86400000)) {
    throw ArgumentError('Use free-time windows of at most 24 hours.');
  }
  final slots = <int>{};
  final ceiling = now + 14 * 86400000;
  for (final w in windows) {
    for (
      int m = ((max(w.start, now) + 59999) ~/ 60000) * 60000;
      m + 60000 <= min(w.end, ceiling);
      m += 60000
    ) {
      if (!commitments.any((b) => m < b.end && m + 60000 > b.start)) {
        slots.add(m);
      }
    }
  }
  final free = slots.toList()..sort();
  final remaining = {for (final t in tasks) t.id: t.minutes};
  final load = <int, int>{};
  final allocations = <int, String>{};
  final ordered = [...tasks]
    ..sort((a, b) {
      if (candidate) {
        final aFree = free.where((s) => s + 60000 <= a.deadline).length;
        final bFree = free.where((s) => s + 60000 <= b.deadline).length;
        final slack = (aFree - a.minutes).compareTo(bFree - b.minutes);
        if (slack != 0) return slack;
        final priority = b.priority.compareTo(a.priority);
        if (priority != 0) return priority;
      }
      final date = a.deadline.compareTo(b.deadline);
      return date == 0 ? a.id.compareTo(b.id) : date;
    });
  for (final task in ordered) {
    final byDay = <int, List<int>>{};
    for (final slot in free.where(
      (s) => s + 60000 <= task.deadline && !allocations.containsKey(s),
    )) {
      byDay.putIfAbsent(slot ~/ 86400000, () => []).add(slot);
    }
    final cursor = {for (final day in byDay.keys) day: 0};
    while (remaining[task.id]! > 0 && byDay.isNotEmpty) {
      final days = byDay.keys.toList()
        ..sort((a, b) {
          final balance = candidate
              ? (load[a] ?? 0).compareTo(load[b] ?? 0)
              : 0;
          return balance == 0 ? a.compareTo(b) : balance;
        });
      final day = days.first, index = cursor[day]!;
      final slot = byDay[day]![index];
      cursor[day] = index + 1;
      if (cursor[day] == byDay[day]!.length) byDay.remove(day);
      allocations[slot] = task.id;
      remaining[task.id] = remaining[task.id]! - 1;
      load[slot ~/ 86400000] = (load[slot ~/ 86400000] ?? 0) + 1;
    }
  }
  final times = allocations.keys.toList()..sort();
  final blocks = <StudyBlock>[];
  for (final time in times) {
    if (blocks.isNotEmpty &&
        blocks.last.taskId == allocations[time] &&
        blocks.last.end == time) {
      final last = blocks.removeLast();
      blocks.add(StudyBlock(last.taskId, last.start, time + 60000));
    } else {
      blocks.add(StudyBlock(allocations[time]!, time, time + 60000));
    }
  }
  return StudyPlan(blocks, remaining, [
    candidate
        ? 'Tightest available-time slack first; priority breaks ties. Balance minutes across available days.'
        : 'Deadline-first, then task ID; fill earliest available minutes.',
    'Only whole minutes in the next 14 days are used. Existing accepted commitments are excluded.',
    'This is a local, bounded heuristic. Suggestions never accept or reserve group sessions.',
    for (final t in tasks.where((t) => remaining[t.id]! > 0))
      '${t.title}: ${remaining[t.id]} minutes could not fit before its deadline.',
  ]);
}
