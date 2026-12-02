import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'groups.dart';
import 'plan_panel.dart';
import 'rooms.dart';
import 'study_api.dart';
import '../app_services.dart';

class WorkspaceSection extends StatelessWidget {
  const WorkspaceSection({super.key, required this.section, required this.api});
  final String section;
  final StudyApi api;
  @override
  Widget build(BuildContext context) {
    return switch (section) {
      'Rooms' => RoomsPanel(db: api.db),
      'Groups' => GroupsPanel(api: api),
      'Plan' => PlanPanel(
        api: api,
        helperEnabled: AppServices.helperEnabled.value,
      ),
      'Focus' => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'One session. A shared clock.',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          const Text(
            'Open your study circle, accept a conflict-free session, then use its shared timer. Every participant sees the same server state. The clock resynchronizes on resume and reconnect.',
          ),
          const SizedBox(height: 20),
          GroupsPanel(api: api),
        ],
      ),
      _ => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Your next chapter.',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: api.db.doc('calendars/${api.uid}').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text('Your accepted sessions could not load.');
              }
              if (!snapshot.hasData) return const LinearProgressIndicator();
              final entries =
                  (snapshot.data!.data()?['entries'] as List? ?? [])
                      .where(
                        (e) =>
                            (e['end'] as int) >
                            DateTime.now().millisecondsSinceEpoch,
                      )
                      .toList()
                    ..sort(
                      (a, b) =>
                          (a['start'] as int).compareTo(b['start'] as int),
                    );
              if (entries.isEmpty) {
                return const Text(
                  'No accepted sessions yet. Find a circle and propose a time.',
                );
              }
              return Column(
                children: entries
                    .map(
                      (e) => Card(
                        child: ListTile(
                          title: Text(
                            'Study session · ${DateTime.fromMillisecondsSinceEpoch(e['start'] as int)}',
                          ),
                          subtitle: const Text('Open circle and timer'),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => GroupPage(
                                api: api,
                                groupId: e['groupId'] as String,
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            'Room for your people.',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          GroupsPanel(api: api),
        ],
      ),
    };
  }
}
