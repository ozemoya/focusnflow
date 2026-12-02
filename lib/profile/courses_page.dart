import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class CoursesPage extends StatefulWidget {
  const CoursesPage({super.key, required this.db, required this.uid});
  final FirebaseFirestore db;
  final String uid;
  @override
  State<CoursesPage> createState() => _CoursesPageState();
}

class _CoursesPageState extends State<CoursesPage> {
  final code = TextEditingController(), title = TextEditingController();
  final form = GlobalKey<FormState>();
  String? selected, error;
  bool busy = false;
  late final stream = widget.db
      .collection('studyData/${widget.uid}/courses')
      .orderBy('code')
      .limit(50)
      .snapshots();
  @override
  void dispose() {
    code.dispose();
    title.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => busy = true);
    selected ??= widget.db.collection('unused').doc().id;
    try {
      await widget.db
          .doc('studyData/${widget.uid}/courses/$selected')
          .set({'code': code.text.trim(), 'title': title.text.trim()})
          .timeout(const Duration(seconds: 15));
      if (mounted) {
        setState(() {
          code.clear();
          title.clear();
          selected = null;
          error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              error = 'Save is not confirmed. Check your connection and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('My courses')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Private course labels for your study organizer. Only you can read or edit these records.',
          ),
          Form(
            key: form,
            child: Column(
              children: [
                TextFormField(
                  controller: code,
                  enabled: !busy,
                  maxLength: 30,
                  decoration: const InputDecoration(labelText: 'Course code'),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Enter a course code.'
                      : null,
                ),
                TextFormField(
                  controller: title,
                  enabled: !busy,
                  maxLength: 80,
                  decoration: const InputDecoration(labelText: 'Course title'),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Enter a title.' : null,
                ),
                FilledButton(
                  onPressed: busy ? null : save,
                  child: Text(selected == null ? 'Add course' : 'Save course'),
                ),
                if (selected != null)
                  TextButton(
                    onPressed: busy
                        ? null
                        : () {
                            setState(() {
                              selected = null;
                              code.clear();
                              title.clear();
                            });
                          },
                    child: const Text('Cancel edit'),
                  ),
              ],
            ),
          ),
          if (busy) const LinearProgressIndicator(),
          if (error != null) Text(error!),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: stream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text(
                  'Courses unavailable. Sign in and reconnect.',
                );
              }
              if (!snapshot.hasData) return const LinearProgressIndicator();
              if (snapshot.data!.docs.isEmpty) {
                return const Text('No courses yet.');
              }
              return Column(
                children: snapshot.data!.docs
                    .map(
                      (d) => ListTile(
                        title: Text(d['code'] as String),
                        subtitle: Text(d['title'] as String),
                        onTap: busy
                            ? null
                            : () => setState(() {
                                selected = d.id;
                                code.text = d['code'] as String;
                                title.text = d['title'] as String;
                              }),
                        trailing: IconButton(
                          tooltip: 'Delete course',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: busy
                              ? null
                              : () async {
                                  try {
                                    await d.reference.delete().timeout(
                                      const Duration(seconds: 15),
                                    );
                                  } catch (_) {
                                    if (mounted) {
                                      setState(
                                        () => error = 'Delete is not confirmed. Reconnect and check the list.',
                                      );
                                    }
                                  }
                                },
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    ),
  );
}
