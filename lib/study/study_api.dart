import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../app_services.dart';

class StudyApi {
  StudyApi(this.db, this.functions, this.uid);
  final FirebaseFirestore db;
  final FirebaseFunctions functions;
  final String uid;
  String newId() => db.collection('unused').doc().id;
  Future<Map<String, dynamic>> command(Map<String, dynamic> data) async {
    try {
      final result = await functions
          .httpsCallable(
            'studyCommand',
            options: HttpsCallableOptions(timeout: const Duration(seconds: 30)),
          )
          .call<Map<String, dynamic>>(data);
      final event = switch (data['action']) {
        'joinGroup' => 'join_group',
        'createGroup' => 'create_group',
        'acceptSession' => 'accept_session',
        'timer' => 'timer_command',
        _ => null,
      };
      if (event != null) AppServices.event(event);
      return result.data;
    } on FirebaseFunctionsException catch (e) {
      throw StudyFailure(switch (e.code) {
        'unauthenticated' => 'Sign in again to continue.',
        'permission-denied' =>
          'You no longer have access to this group or action.',
        'resource-exhausted' =>
          'The group is full or the account limit was reached.',
        'already-exists' => 'That time overlaps another session, or this request ID is already used.',
        'aborted' => 'Someone changed this record. Refresh and retry.',
        'invalid-argument' =>
          'Check the fields and choose a valid time and current members.',
        'failed-precondition' =>
          'This action is no longer available. Refresh and check membership.',
        'not-found' => 'The group or session is no longer available.',
        _ => 'The service could not finish. Check your connection and retry. No success was confirmed.',
      });
    }
  }
}

class StudyFailure implements Exception {
  const StudyFailure(this.message);
  final String message;
  @override
  String toString() => message;
}
