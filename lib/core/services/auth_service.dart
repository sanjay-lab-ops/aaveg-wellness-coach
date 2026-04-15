import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<void> sendOtp({
    required String phone,
    required void Function(PhoneAuthCredential) verificationCompleted,
    required void Function(FirebaseAuthException) verificationFailed,
    required void Function(String verificationId, int? resendToken) codeSent,
    required void Function(String verificationId) codeAutoRetrievalTimeout,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phone,
      verificationCompleted: verificationCompleted,
      verificationFailed: verificationFailed,
      codeSent: codeSent,
      codeAutoRetrievalTimeout: codeAutoRetrievalTimeout,
      timeout: const Duration(seconds: 60),
    );
  }

  Future<UserCredential> verifyOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    return await _auth.signInWithCredential(credential);
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<bool> isCoach(String uid) async {
    try {
      final doc = await _db.collection('coaches').doc(uid).get();
      return doc.exists;
    } catch (_) {
      return false;
    }
  }

  Future<void> ensureCoachDocument({
    required String uid,
    required String phone,
  }) async {
    final doc = await _db.collection('coaches').doc(uid).get();
    if (!doc.exists) {
      await _db.collection('coaches').doc(uid).set({
        'name': '',
        'phone': phone,
        'email': null,
        'photoUrl': null,
        'herbalifeSponsorId': null,
        'rank': 'member',
        'volumePoints': 0,
        'clubName': 'My Club',
        'clubLocation': null,
        'hasFoodLicense': false,
        'fssaiLicenseNumber': null,
        'fssaiExpiryDate': null,
        'isYogaInstructor': false,
        'isNutritionCoach': false,
        'certifications': [],
        'totalMembers': 0,
        'activeMembers': 0,
        'joinedAt': Timestamp.fromDate(DateTime.now()),
      });
    }
  }
}
