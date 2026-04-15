import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aaveg/core/models/coach_model.dart';
import 'package:aaveg/core/providers/auth_provider.dart';

final coachServiceProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseFirestore.instance,
);

final coachProvider = StreamProvider<Coach?>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(null);
  final db = ref.read(coachServiceProvider);
  final docRef = db.collection('coaches').doc(user.uid);

  // Auto-create coach document if it doesn't exist
  docRef.get().then((doc) {
    if (!doc.exists) {
      docRef.set({
        'name': 'Vinod M.',
        'phone': user.phoneNumber ?? '',
        'email': null,
        'photoUrl': null,
        'herbalifeSponsorId': null,
        'rank': 'supervisor',
        'volumePoints': 0,
        'clubName': 'My Shake Club',
        'clubLocation': null,
        'hasFoodLicense': false,
        'fssaiLicenseNumber': null,
        'fssaiExpiryDate': null,
        'isYogaInstructor': true,
        'isNutritionCoach': true,
        'certifications': [],
        'totalMembers': 0,
        'activeMembers': 0,
        'joinedAt': Timestamp.fromDate(DateTime.now()),
      });
    }
  });

  return docRef
      .snapshots()
      .map((doc) => doc.exists ? Coach.fromFirestore(doc) : null);
});
