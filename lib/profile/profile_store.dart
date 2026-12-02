import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class StudyProfile {
  const StudyProfile(this.displayName, this.reminders);
  final String displayName;
  final bool reminders;
}

String? validateDisplayName(String? value) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return 'Enter a display name.';
  if (name.length > 80) return 'Use no more than 80 characters.';
  return null;
}

abstract interface class ProfileStore {
  Future<StudyProfile?> read(String uid);
  Future<void> save(String uid, StudyProfile profile);
}

class FirestoreProfileStore implements ProfileStore {
  FirestoreProfileStore(this.db, this.auth);
  final FirebaseFirestore db;
  final FirebaseAuth auth;

  void requireOwner(String uid) {
    if (uid.isEmpty || auth.currentUser?.uid != uid) {
      throw StateError('Profile owner is not signed in.');
    }
  }

  @override
  Future<StudyProfile?> read(String uid) async {
    requireOwner(uid);
    final snapshot = await db
        .collection('profiles')
        .doc(uid)
        .get(const GetOptions(source: Source.server));
    requireOwner(uid);
    final data = snapshot.data();
    if (data == null) return null;
    return StudyProfile(
      data['displayName'] as String,
      data['reminders'] as bool,
    );
  }

  @override
  Future<void> save(String uid, StudyProfile profile) async {
    requireOwner(uid);
    if (validateDisplayName(profile.displayName) != null) {
      throw ArgumentError('Invalid display name.');
    }
    final ref = db.collection('profiles').doc(uid);
    await db.runTransaction(
      (transaction) async {
        final snapshot = await transaction.get(ref);
        requireOwner(uid);
        transaction.set(ref, {
          'displayName': profile.displayName.trim(),
          'reminders': profile.reminders,
          'createdAt': snapshot.exists
              ? snapshot.data()!['createdAt']
              : FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      },
      timeout: const Duration(seconds: 15),
      maxAttempts: 3,
    );
  }
}
