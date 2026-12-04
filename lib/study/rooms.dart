import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../ui/study_art.dart';

String occupancyLabel(
  Map<String, dynamic> room,
  DateTime now, {
  bool cached = false,
}) {
  final stamp = room['reportedAt'];
  final count = room['occupied'];
  if (cached) return 'Offline · occupancy unconfirmed';
  if (stamp is! Timestamp || count is! int || count < 0) {
    return 'Occupancy unknown';
  }
  final age = now.difference(stamp.toDate());
  if (age.isNegative || age > const Duration(minutes: 5)) {
    return 'Availability not confirmed · old or invalid report; check before visiting';
  }
  final capacity = room['capacity'];
  if (capacity is! int || capacity < 1 || count > capacity) {
    return 'Occupancy unknown';
  }
  return count >= capacity
      ? 'Full · synthetic report'
      : '${capacity - count} seats free · synthetic report';
}

class RoomsPanel extends StatefulWidget {
  const RoomsPanel({super.key, required this.db});
  final FirebaseFirestore db;
  @override
  State<RoomsPanel> createState() => _RoomsPanelState();
}

class _RoomsPanelState extends State<RoomsPanel> {
  String query = '', amenity = 'All';
  int seats = 1;
  Stream<QuerySnapshot<Map<String, dynamic>>> roomStream(int minimumSeats) =>
      widget.db
          .collection('rooms')
          .where('capacity', isGreaterThanOrEqualTo: minimumSeats)
          .orderBy('capacity')
          .orderBy('name')
          .snapshots(includeMetadataChanges: true);
  late Stream<QuerySnapshot<Map<String, dynamic>>> stream = roomStream(seats);
  Timer? clock;
  @override
  void initState() {
    super.initState();
    clock = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    clock?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Find your kind of quiet.',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 16),
      TextField(
        decoration: const InputDecoration(
          labelText: 'Search rooms',
          prefixIcon: Icon(Icons.search),
        ),
        onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        children: ['All', 'Quiet', 'Whiteboard', 'Outlets']
            .map(
              (a) => ChoiceChip(
                label: Text(a),
                selected: amenity == a,
                onSelected: (_) => setState(() => amenity = a),
              ),
            )
            .toList(),
      ),
      Row(
        children: [
          const Expanded(child: Text('Minimum capacity')),
          DropdownButton<int>(
            value: seats,
            items: [1, 4, 8]
                .map((n) => DropdownMenuItem(value: n, child: Text('$n seats')))
                .toList(),
            onChanged: (v) => setState(() {
              seats = v!;
              stream = roomStream(seats);
            }),
          ),
        ],
      ),
      const Text(
        'Demonstration catalog. Reports are synthetic, not campus sensors. Reports older than 5 minutes cannot confirm current availability.',
      ),
      const SizedBox(height: 16),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Text(
              'Rooms could not load. Check your connection and sign-in.',
            );
          }
          if (!snapshot.hasData) return const LinearProgressIndicator();
          final rooms = snapshot.data!.docs.where((d) {
            final r = d.data();
            return (r['name'] as String? ?? '').toLowerCase().contains(query) &&
                (r['capacity'] as int? ?? 0) >= seats &&
                (amenity == 'All' ||
                    (r['amenities'] as List? ?? []).contains(amenity));
          }).toList();
          if (rooms.isEmpty) {
            return const Text('No rooms match. Try fewer filters.');
          }
          return Column(
            children: rooms.map((d) {
              final r = d.data();
              return Card(
                clipBehavior: Clip.antiAlias,
                margin: const EdgeInsets.only(bottom: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 150, child: StudyArt(scene: 1)),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r['name'] as String? ?? 'Study room',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(
                            '${r['capacity']} seats · ${(r['amenities'] as List? ?? []).join(' · ')}',
                          ),
                          const SizedBox(height: 8),
                          Text(
                            occupancyLabel(
                              r,
                              DateTime.now(),
                              cached: snapshot.data!.metadata.isFromCache,
                            ),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          if (r['reportedAt'] is Timestamp)
                            Text(
                              'Reported ${(r['reportedAt'] as Timestamp).toDate().toLocal()}',
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          );
        },
      ),
    ],
  );
}
