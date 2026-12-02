import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'shared_timer.dart';
import 'study_api.dart';

class FocusPanel extends StatefulWidget {
  const FocusPanel({super.key, required this.api});
  final StudyApi api;
  @override
  State<FocusPanel> createState() => _FocusPanelState();
}

class _FocusPanelState extends State<FocusPanel> {
  String? selected;
  late final sessions = widget.api.db
      .doc('calendars/${widget.api.uid}')
      .snapshots();
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xff825345),
          borderRadius: BorderRadius.circular(28),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'A CHAPTER OF FOCUS',
              style: TextStyle(
                color: Color(0xffead8c1),
                letterSpacing: 1.5,
                fontSize: 11,
              ),
            ),
            SizedBox(height: 16),
            Text(
              'One thing\nat a time.',
              style: TextStyle(
                color: Color(0xfffffdf6),
                fontSize: 32,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Choose an accepted session below. Your circle shares one clock, even when you pause or step away.',
              style: TextStyle(color: Color(0xfffffdf6), height: 1.5),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: sessions,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Text(
              'Your sessions could not load. Sign in and reconnect.',
            );
          }
          if (!snapshot.hasData) return const LinearProgressIndicator();
          final entries =
              (snapshot.data!.data()?['entries'] as List? ?? [])
                  .where(
                    (s) =>
                        (s['end'] as int) >
                        DateTime.now().millisecondsSinceEpoch,
                  )
                  .toList()
                ..sort(
                  (a, b) => (a['start'] as int).compareTo(b['start'] as int),
                );
          if (entries.isEmpty) {
            return const Text(
              'No accepted session yet. Open Groups, publish free time in Plan and accept a proposal to begin.',
            );
          }
          final keys = entries
              .map((s) => '${s['groupId']}/${s['sessionId']}')
              .toList();
          if (!keys.contains(selected)) selected = keys.first;
          final entry = entries[keys.indexOf(selected!)];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                key: ValueKey('session-picker:$selected'),
                initialValue: selected,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Accepted session',
                ),
                items: [
                  for (var i = 0; i < entries.length; i++)
                    DropdownMenuItem(
                      value: keys[i],
                      child: Text(
                        '${DateTime.fromMillisecondsSinceEpoch(entries[i]['start'] as int)}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => selected = value),
              ),
              SharedTimer(
                key: ValueKey('shared-timer:$selected'),
                api: widget.api,
                groupId: entry['groupId'] as String,
                sessionId: entry['sessionId'] as String,
              ),
              const SizedBox(height: 16),
              const Text(
                'The server checks membership and participant access for every action. Unconfirmed clock or offline state stays labeled.',
              ),
            ],
          );
        },
      ),
    ],
  );
}
