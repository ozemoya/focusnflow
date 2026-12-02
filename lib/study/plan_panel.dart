import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'planner.dart';
import 'study_api.dart';

class PlanPanel extends StatefulWidget {
  const PlanPanel({super.key, required this.api, this.helperEnabled = true});
  final StudyApi api;
  final bool helperEnabled;
  @override
  State<PlanPanel> createState() => _PlanPanelState();
}

class _PlanPanelState extends State<PlanPanel> {
  late final tasks = widget.api.db
      .collection('studyData/${widget.api.uid}/tasks')
      .orderBy('deadline')
      .snapshots();
  late final availability = widget.api.db
      .doc('studyWindows/${widget.api.uid}')
      .snapshots();
  List<StudyTask> current = [];
  List<TimeWindow> windows = [];
  StudyPlan? candidate, baseline;
  bool busy = false;
  String? error;
  Future<void> editTask({String? id, Map<String, dynamic>? old}) async {
    final title = TextEditingController(text: old?['title'] as String? ?? ''),
        duration = TextEditingController(text: '${old?['minutes'] ?? 30}');
    final form = GlobalKey<FormState>();
    int priority = old?['priority'] as int? ?? 2;
    var deadline = old == null
        ? DateTime.now().add(const Duration(days: 2))
        : DateTime.fromMillisecondsSinceEpoch(old['deadline'] as int);
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(old == null ? 'Add a task' : 'Edit task'),
          content: SingleChildScrollView(
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: title,
                    maxLength: 80,
                    decoration: const InputDecoration(labelText: 'Task'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Enter a title.' : null,
                  ),
                  TextFormField(
                    controller: duration,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Minutes · 1–480',
                    ),
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      return n == null || n < 1 || n > 480
                          ? 'Use 1–480 whole minutes.'
                          : null;
                    },
                  ),
                  DropdownButtonFormField<int>(
                    initialValue: priority,
                    decoration: const InputDecoration(labelText: 'Priority'),
                    items: [1, 2, 3]
                        .map(
                          (n) => DropdownMenuItem(
                            value: n,
                            child: Text('$n ${n == 3 ? '(high)' : ''}'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => update(() => priority = v!),
                  ),
                  TextButton(
                    onPressed: () async {
                      final day = await showDatePicker(
                        context: context,
                        initialDate: deadline.isBefore(DateTime.now())
                            ? DateTime.now()
                            : deadline,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (day == null || !context.mounted) return;
                      final time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.fromDateTime(deadline),
                      );
                      if (time != null) {
                        update(
                          () => deadline = DateTime(
                            day.year,
                            day.month,
                            day.day,
                            time.hour,
                            time.minute,
                          ),
                        );
                      }
                    },
                    child: Text('Deadline: $deadline'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (form.currentState!.validate()) {
                  Navigator.pop(context, {
                    'title': title.text.trim(),
                    'minutes': int.parse(duration.text),
                    'priority': priority,
                    'deadline': deadline.millisecondsSinceEpoch,
                  });
                }
              },
              child: const Text('Save task'),
            ),
          ],
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 350));
    title.dispose();
    duration.dispose();
    if (result == null || !mounted) return;
    await write(
      () => widget.api.db
          .collection('studyData/${widget.api.uid}/tasks')
          .doc(id ?? widget.api.newId())
          .set(result),
    );
  }

  Future<void> write(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = null;
      candidate = null;
      baseline = null;
    });
    try {
      await action().timeout(const Duration(seconds: 15));
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Save/delete is not confirmed. Reconnect and check the latest records before retrying.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> addWindow() async {
    final day = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 13)),
    );
    if (day == null || !mounted) return;
    final start = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 16, minute: 0),
    );
    if (start == null || !mounted) return;
    final end = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 18, minute: 0),
    );
    if (end == null || !mounted) return;
    final a = DateTime(day.year, day.month, day.day, start.hour, start.minute),
        b = DateTime(day.year, day.month, day.day, end.hour, end.minute);
    if (!b.isAfter(a) || windows.length >= 28) {
      setState(
        () => error = 'Choose an end after the start; maximum 28 windows.',
      );
      return;
    }
    await saveWindows([
      ...windows,
      TimeWindow(a.millisecondsSinceEpoch, b.millisecondsSinceEpoch),
    ]);
  }

  Future<void> saveWindows(List<TimeWindow> values) => write(() async {
    await widget.api.command({
      'action': 'setAvailability',
      'windows': values.map((w) => {'start': w.start, 'end': w.end}).toList(),
    });
  });
  Future<void> generate() async {
    setState(() {
      busy = true;
      error = null;
      candidate = null;
      baseline = null;
    });
    try {
      final calendar = await widget.api.db
          .doc('calendars/${widget.api.uid}')
          .get(const GetOptions(source: Source.server));
      final commitments = (calendar.data()?['entries'] as List? ?? [])
          .map((e) => TimeWindow(e['start'] as int, e['end'] as int))
          .toList();
      final now = DateTime.now().millisecondsSinceEpoch;
      final a = buildStudyPlan(
        current,
        windows,
        commitments: commitments,
        now: now,
        candidate: widget.helperEnabled,
      );
      final b = buildStudyPlan(
        current,
        windows,
        commitments: commitments,
        now: now,
        candidate: false,
      );
      if (mounted) {
        setState(() {
          candidate = a;
          baseline = b;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Could not verify commitments or plan inputs. Reconnect before generating a plan.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Make a little room.',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const Text(
        'Your tasks and free time stay private. Publish free-time windows before accepting group sessions. Suggestions do not reserve sessions.',
      ),
      if (busy) const LinearProgressIndicator(),
      if (error != null) Text(error!),
      FilledButton.icon(
        onPressed: busy ? null : () => editTask(),
        icon: const Icon(Icons.add),
        label: const Text('Add task'),
      ),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: tasks,
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Text('Tasks unavailable.');
          if (!snapshot.hasData) return const LinearProgressIndicator();
          current = snapshot.data!.docs
              .map(
                (d) => StudyTask(
                  d.id,
                  d['title'] as String,
                  d['minutes'] as int,
                  d['deadline'] as int,
                  priority: d['priority'] as int,
                ),
              )
              .toList();
          if (current.isEmpty) {
            return const Text('A clean page. Add a task to get started.');
          }
          return Column(
            children: snapshot.data!.docs
                .map(
                  (d) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(d['title'] as String),
                    subtitle: Text(
                      '${d['minutes']} min · due ${DateTime.fromMillisecondsSinceEpoch(d['deadline'] as int)}${d.metadata.hasPendingWrites ? ' · awaiting server' : ''}',
                    ),
                    onTap: busy
                        ? null
                        : () => editTask(id: d.id, old: d.data()),
                    trailing: IconButton(
                      tooltip: 'Delete task',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: busy
                          ? null
                          : () => write(() => d.reference.delete()),
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
      const Divider(),
      Text('Your free time', style: Theme.of(context).textTheme.titleLarge),
      OutlinedButton(
        onPressed: busy ? null : addWindow,
        child: const Text('Add available window'),
      ),
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: availability,
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Text('Availability unavailable.');
          windows = (snapshot.data?.data()?['windows'] as List? ?? [])
              .map((w) => TimeWindow(w['start'] as int, w['end'] as int))
              .toList();
          return Column(
            children: [
              for (var i = 0; i < windows.length; i++)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${DateTime.fromMillisecondsSinceEpoch(windows[i].start)} → ${DateTime.fromMillisecondsSinceEpoch(windows[i].end)}',
                  ),
                  trailing: IconButton(
                    tooltip: 'Remove free-time window',
                    icon: const Icon(Icons.close),
                    onPressed: busy
                        ? null
                        : () => saveWindows([...windows]..removeAt(i)),
                  ),
                ),
            ],
          );
        },
      ),
      FilledButton(
        onPressed: busy ? null : generate,
        child: Text(
          widget.helperEnabled
              ? 'Compare study plans'
              : 'Build deadline-first plan',
        ),
      ),
      if (candidate != null) ...[
        Text('Suggested plan', style: Theme.of(context).textTheme.titleLarge),
        Text(
          'Uncovered ${candidate!.uncoveredMinutes} min · ${candidate!.deadlineMisses} incomplete tasks · daily spread ${candidate!.workloadSpread(windows).toStringAsFixed(1)} min',
        ),
        Text(
          'Deadline-first: ${baseline!.uncoveredMinutes} uncovered min · ${baseline!.deadlineMisses} incomplete tasks · spread ${baseline!.workloadSpread(windows).toStringAsFixed(1)} min',
        ),
        for (final reason in candidate!.explanations)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(reason),
          ),
        for (final b in candidate!.blocks.take(100))
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              current.where((t) => t.id == b.taskId).firstOrNull?.title ??
                  'Task',
            ),
            subtitle: Text(
              '${DateTime.fromMillisecondsSinceEpoch(b.start)} → ${DateTime.fromMillisecondsSinceEpoch(b.end)}',
            ),
          ),
        if (candidate!.blocks.length > 100)
          const Text(
            'Showing the first 100 blocks. Reduce fragmentation or task count to inspect a shorter plan.',
          ),
      ],
    ],
  );
}
