import 'dart:async';

import 'package:firebase_storage/firebase_storage.dart';
import '../ui/study_art.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'study_api.dart';
import 'shared_timer.dart';
import 'group_image.dart';

class GroupsPanel extends StatefulWidget {
  const GroupsPanel({super.key, required this.api});
  final StudyApi api;
  @override
  State<GroupsPanel> createState() => _GroupsPanelState();
}

class _GroupsPanelState extends State<GroupsPanel> {
  late final catalog = widget.api.db
      .collection('groupCatalog')
      .orderBy('name')
      .snapshots();
  bool busy = false;
  String? error;
  Future<void> open(String id) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.api.command({'action': 'joinGroup', 'groupId': id});
      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => GroupPage(api: widget.api, groupId: id),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is StudyFailure
              ? e.message
              : 'Could not open the group.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> create() async {
    final name = TextEditingController(), course = TextEditingController();
    final form = GlobalKey<FormState>();
    int capacity = 6;
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Create a study circle'),
          content: SingleChildScrollView(
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: name,
                    maxLength: 80,
                    decoration: const InputDecoration(labelText: 'Group name'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Enter a name.' : null,
                  ),
                  TextFormField(
                    controller: course,
                    maxLength: 80,
                    decoration: const InputDecoration(labelText: 'Course'),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Enter a course.'
                        : null,
                  ),
                  DropdownButtonFormField<int>(
                    initialValue: capacity,
                    decoration: const InputDecoration(labelText: 'Capacity'),
                    items: [2, 4, 6, 8, 12, 20]
                        .map(
                          (n) => DropdownMenuItem(
                            value: n,
                            child: Text('$n members'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => update(() => capacity = v!),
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
                    'name': name.text.trim(),
                    'course': course.text.trim(),
                    'capacity': capacity,
                  });
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 350));
    name.dispose();
    course.dispose();
    if (result == null || !mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    final id = widget.api.newId();
    try {
      await widget.api.command({
        'action': 'createGroup',
        'groupId': id,
        ...result,
      });
      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => GroupPage(api: widget.api, groupId: id),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is StudyFailure
              ? e.message
              : 'Group creation could not be confirmed.',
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
        'Good company. Better focus.',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 14),
      ClipRRect(borderRadius: BorderRadius.circular(24), child: const SizedBox(height: 145, child: StudyArt(scene: 2))),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: busy ? null : create,
        icon: const Icon(Icons.add),
        label: const Text('Create a study group'),
      ),
      if (busy) const LinearProgressIndicator(),
      if (error != null) Text(error!, semanticsLabel: 'Group error: $error'),
      const SizedBox(height: 16),
      const Text(
        'Browse course circles. Opening a circle joins it if space remains. Member identities and messages stay private.',
      ),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: catalog,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Text('The group catalog could not load.');
          }
          if (!snapshot.hasData) return const LinearProgressIndicator();
          if (snapshot.data!.docs.isEmpty) {
            return const Text('No circles yet. Create the first one.');
          }
          return Column(
            children: snapshot.data!.docs.map((d) {
              final g = d.data();
              return Card(
                child: ListTile(
                  title: Text(g['name'] as String),
                  subtitle: Text(
                    '${g['course']} · ${g['memberCount']}/${g['capacity']} members',
                  ),
                  trailing: const Icon(Icons.arrow_forward),
                  onTap: busy ? null : () => open(d.id),
                ),
              );
            }).toList(),
          );
        },
      ),
    ],
  );
}

class GroupPage extends StatefulWidget {
  const GroupPage({super.key, required this.api, required this.groupId});
  final StudyApi api;
  final String groupId;
  @override
  State<GroupPage> createState() => _GroupPageState();
}

class _GroupPageState extends State<GroupPage> {
  final message = TextEditingController();
  String? pendingId, error;
  bool busy = false;
  late final group = widget.api.db
      .doc('groups/${widget.groupId}')
      .snapshots(includeMetadataChanges: true);
  late final messages = widget.api.db
      .collection('groups/${widget.groupId}/messages')
      .orderBy('sentAt', descending: true)
      .limit(50)
      .snapshots();
  late final sessions = widget.api.db
      .collection('groups/${widget.groupId}/sessions')
      .orderBy('start')
      .snapshots();
  Future<bool> run(Map<String, dynamic> command) async {
    if (busy) return false;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.api.command({'groupId': widget.groupId, ...command});
      return true;
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is StudyFailure
              ? e.message
              : 'Could not finish. Refresh and retry.',
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> send() async {
    if (message.text.trim().isEmpty) return;
    pendingId ??= widget.api.newId();
    if (await run({
      'action': 'sendMessage',
      'messageId': pendingId,
      'body': message.text.trim(),
    })) {
      message.clear();
      pendingId = null;
    }
  }

  Future<void> propose(
    Map<String, dynamic> group, {
    String? sessionId,
    Map<String, dynamic>? previous,
  }) async {
    final title = TextEditingController(
      text: previous?['title'] as String? ?? 'Study session',
    );
    final form = GlobalKey<FormState>();
    var when = previous == null
        ? DateTime.now().add(const Duration(hours: 1))
        : DateTime.fromMillisecondsSinceEpoch(previous['start'] as int);
    int minutes = previous == null
        ? 60
        : ((previous['end'] as int) - (previous['start'] as int)) ~/ 60000;
    final members = (group['memberIds'] as List).cast<String>();
    final selected = <String>{widget.api.uid};
    if (previous != null) {
      selected.addAll(
        (previous['participants'] as List).cast<String>().where(
          members.contains,
        ),
      );
    }
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(
            previous == null ? 'Propose a session' : 'Revise proposal',
          ),
          content: SizedBox(
            width: 350,
            child: SingleChildScrollView(
              child: Form(
                key: form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: title,
                      maxLength: 80,
                      decoration: const InputDecoration(labelText: 'Title'),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Enter a title.'
                          : null,
                    ),
                    TextButton(
                      onPressed: () async {
                        final day = await showDatePicker(
                          context: context,
                          initialDate: when,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 89),
                          ),
                        );
                        if (day == null || !context.mounted) return;
                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.fromDateTime(when),
                        );
                        if (time != null) {
                          update(
                            () => when = DateTime(
                              day.year,
                              day.month,
                              day.day,
                              time.hour,
                              time.minute,
                            ),
                          );
                        }
                      },
                      child: Text('Starts: $when'),
                    ),
                    DropdownButtonFormField<int>(
                      initialValue: [25, 45, 60, 90, 120].contains(minutes)
                          ? minutes
                          : 60,
                      items: [25, 45, 60, 90, 120]
                          .map(
                            (n) => DropdownMenuItem(
                              value: n,
                              child: Text('$n minutes'),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => update(() => minutes = v!),
                    ),
                    const Text(
                      'Invite current members. Times are shown in your device timezone.',
                    ),
                    for (final uid in members)
                      CheckboxListTile(
                        title: Text(
                          uid == widget.api.uid
                              ? 'You'
                              : 'Member ${uid.substring(0, uid.length.clamp(0, 6))}',
                        ),
                        value: selected.contains(uid),
                        onChanged: uid == widget.api.uid
                            ? null
                            : (v) => update(() {
                                if (v!) {
                                  selected.add(uid);
                                } else {
                                  selected.remove(uid);
                                }
                              }),
                      ),
                  ],
                ),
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
                    'start': when.millisecondsSinceEpoch,
                    'end': when
                        .add(Duration(minutes: minutes))
                        .millisecondsSinceEpoch,
                    'participants': selected.toList(),
                  });
                }
              },
              child: const Text('Save proposal'),
            ),
          ],
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 350));
    title.dispose();
    if (result != null && mounted) {
      await run({
        'action': previous == null ? 'proposeSession' : 'reviseSession',
        'sessionId': sessionId ?? widget.api.newId(),
        ...result,
      });
    }
  }

  @override
  void dispose() {
    message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Study circle')),
    body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: group,
      builder: (context, snap) {
        final g = snap.data?.data();
        if (snap.hasError) {
          message.clear();
          return const Center(
            child: Text(
              'Group access is unavailable. You may have left or been removed.',
            ),
          );
        }
        if (g == null) return const Center(child: CircularProgressIndicator());
        if (!(g['memberIds'] as List).contains(widget.api.uid)) {
          return const Center(child: Text('You are no longer a member.'));
        }
        final owner = g['owner'] == widget.api.uid;
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              g['name'] as String,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Text(
              '${g['course']} · ${(g['memberIds'] as List).length}/${g['capacity']} members',
            ),
            if (snap.data!.metadata.isFromCache)
              const Text(
                'Offline/cached membership. Actions require server confirmation.',
              ),
            if (busy) const LinearProgressIndicator(),
            if (error != null) Text(error!),
            ExpansionTile(
              title: const Text('Members'),
              children: [
                for (final uid in g['memberIds'] as List)
                  ListTile(
                    title: Text(
                      uid == widget.api.uid
                          ? 'You'
                          : 'Member ${uid.toString().substring(0, 6)}',
                    ),
                    trailing: owner && uid != widget.api.uid
                        ? IconButton(
                            tooltip: 'Remove member',
                            icon: const Icon(Icons.person_remove_outlined),
                            onPressed: busy
                                ? null
                                : () => run({
                                    'action': 'removeMember',
                                    'memberId': uid,
                                  }),
                          )
                        : null,
                  ),
              ],
            ),
            if (!owner)
              TextButton(
                onPressed: busy
                    ? null
                    : () async {
                        if (await run({'action': 'leaveGroup'}) &&
                            context.mounted) {
                          Navigator.pop(context);
                        }
                      },
                child: const Text('Leave group'),
              ),
            const Divider(),
            FilledButton.icon(
              onPressed: busy ? null : () => propose(g),
              icon: const Icon(Icons.calendar_month),
              label: const Text('Propose a session'),
            ),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: sessions,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Text('Sessions unavailable.');
                }
                if (!snapshot.hasData) return const LinearProgressIndicator();
                if (snapshot.data!.docs.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('No sessions yet.'),
                  );
                }
                return Column(
                  children: snapshot.data!.docs.map((d) {
                    final s = d.data();
                    final canEdit = owner || s['owner'] == widget.api.uid;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s['title'] as String,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              '${DateTime.fromMillisecondsSinceEpoch(s['start'] as int)} → ${DateTime.fromMillisecondsSinceEpoch(s['end'] as int)}',
                            ),
                            Text('Status: ${s['status']}'),
                            if (canEdit && s['status'] == 'proposed')
                              Wrap(
                                spacing: 8,
                                children: [
                                  TextButton(
                                    onPressed: busy
                                        ? null
                                        : () => propose(
                                            g,
                                            sessionId: d.id,
                                            previous: s,
                                          ),
                                    child: const Text('Revise'),
                                  ),
                                  FilledButton(
                                    onPressed: busy
                                        ? null
                                        : () => run({
                                            'action': 'acceptSession',
                                            'sessionId': d.id,
                                            'revision': s['revision'],
                                          }),
                                    child: const Text('Accept if free'),
                                  ),
                                ],
                              ),
                            if (canEdit && s['status'] != 'cancelled')
                              TextButton(
                                onPressed: busy
                                    ? null
                                    : () => run({
                                        'action': 'cancelSession',
                                        'sessionId': d.id,
                                        'revision': s['revision'],
                                      }),
                                child: const Text('Cancel session'),
                              ),
                            if (s['status'] == 'accepted' &&
                                (s['participants'] as List).contains(
                                  widget.api.uid,
                                ))
                              SharedTimer(
                                api: widget.api,
                                groupId: widget.groupId,
                                sessionId: d.id,
                              ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            const Divider(),
            Text(
              'At the shared table',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Text(
              'Latest 50 messages. Failed sends stay below; retry keeps the same delivery ID.',
            ),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: messages,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Text(
                    'Messages unavailable. Membership may have changed.',
                  );
                }
                if (!snapshot.hasData) return const LinearProgressIndicator();
                final docs = snapshot.data!.docs.toList()
                  ..sort((a, b) {
                    final time = (a.data()['sentAt'] as int).compareTo(
                      b.data()['sentAt'] as int,
                    );
                    return time == 0 ? a.id.compareTo(b.id) : time;
                  });
                if (docs.isEmpty) return const Text('Start the conversation.');
                return Column(
                  children: docs.map((d) {
                    final m = d.data();
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        m['deleted'] == true
                            ? 'Message removed'
                            : m['body'] as String,
                      ),
                      subtitle: Text(
                        '${m['author'] == widget.api.uid ? 'You' : 'Member'} · ${DateTime.fromMillisecondsSinceEpoch(m['sentAt'] as int)}',
                      ),
                      trailing:
                          (owner || m['author'] == widget.api.uid) &&
                              m['deleted'] != true
                          ? IconButton(
                              tooltip: 'Delete message',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: busy
                                  ? null
                                  : () => run({
                                      'action': 'deleteMessage',
                                      'messageId': d.id,
                                    }),
                            )
                          : null,
                    );
                  }).toList(),
                );
              },
            ),
            TextField(
              controller: message,
              enabled: !busy,
              maxLength: 1000,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Message'),
              onChanged: (_) {
                pendingId = null;
              },
            ),
            FilledButton(
              onPressed: busy ? null : send,
              child: Text(pendingId == null ? 'Send message' : 'Retry message'),
            ),
            const SizedBox(height: 24),
            GroupImagePanel(
              groupId: widget.groupId,
              uid: widget.api.uid,
              storage: FirebaseStorage.instanceFor(app: widget.api.db.app),
            ),
          ],
        );
      },
    ),
  );
}
