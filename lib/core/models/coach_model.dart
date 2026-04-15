import 'package:cloud_firestore/cloud_firestore.dart';

enum CoachRank {
  member,
  supervisor,
  worldTeam,
  globalExpansionTeam,
  millionDollarTeam,
  president,
}

class Coach {
  final String id;
  final String name;
  final String phone;
  final String? email;
  final String? photoUrl;

  // Herbalife
  final String? herbalifeSponsorId;
  final CoachRank rank;
  final double volumePoints;

  // Club
  final String clubName;
  final ClubLocationData? clubLocation;
  final String? clubPhotoUrl;
  final String? clubAddress;

  // Food license (FSSAI)
  final bool hasFoodLicense;
  final String? fssaiLicenseNumber;
  final DateTime? fssaiExpiryDate;

  // Yoga / Wellness cert
  final bool isYogaInstructor;
  final bool isNutritionCoach;
  final List<String> certifications;

  // Stats
  final int totalMembers;
  final int activeMembers;
  final DateTime joinedAt;

  const Coach({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    this.photoUrl,
    this.herbalifeSponsorId,
    this.rank = CoachRank.member,
    this.volumePoints = 0,
    required this.clubName,
    this.clubLocation,
    this.clubPhotoUrl,
    this.clubAddress,
    this.hasFoodLicense = false,
    this.fssaiLicenseNumber,
    this.fssaiExpiryDate,
    this.isYogaInstructor = false,
    this.isNutritionCoach = false,
    this.certifications = const [],
    this.totalMembers = 0,
    this.activeMembers = 0,
    required this.joinedAt,
  });

  bool get fssaiExpiringSoon {
    if (fssaiExpiryDate == null) return false;
    return fssaiExpiryDate!.difference(DateTime.now()).inDays < 30;
  }

  factory Coach.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Coach(
      id: doc.id,
      name: d['name'] ?? '',
      phone: d['phone'] ?? '',
      email: d['email'],
      photoUrl: d['photoUrl'],
      herbalifeSponsorId: d['herbalifeSponsorId'],
      rank: CoachRank.values.firstWhere(
        (e) => e.name == d['rank'],
        orElse: () => CoachRank.member,
      ),
      volumePoints: (d['volumePoints'] ?? 0).toDouble(),
      clubName: d['clubName'] ?? 'My Club',
      clubLocation: d['clubLocation'] != null
          ? ClubLocationData.fromMap(d['clubLocation'])
          : null,
      clubPhotoUrl: d['clubPhotoUrl'],
      clubAddress: d['clubAddress'],
      hasFoodLicense: d['hasFoodLicense'] ?? false,
      fssaiLicenseNumber: d['fssaiLicenseNumber'],
      fssaiExpiryDate: d['fssaiExpiryDate'] != null
          ? (d['fssaiExpiryDate'] as Timestamp).toDate()
          : null,
      isYogaInstructor: d['isYogaInstructor'] ?? false,
      isNutritionCoach: d['isNutritionCoach'] ?? false,
      certifications: List<String>.from(d['certifications'] ?? []),
      totalMembers: d['totalMembers'] ?? 0,
      activeMembers: d['activeMembers'] ?? 0,
      joinedAt: (d['joinedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'phone': phone,
        'email': email,
        'photoUrl': photoUrl,
        'herbalifeSponsorId': herbalifeSponsorId,
        'rank': rank.name,
        'volumePoints': volumePoints,
        'clubName': clubName,
        'clubLocation': clubLocation?.toMap(),
        'clubPhotoUrl': clubPhotoUrl,
        'clubAddress': clubAddress,
        'hasFoodLicense': hasFoodLicense,
        'fssaiLicenseNumber': fssaiLicenseNumber,
        'fssaiExpiryDate': fssaiExpiryDate != null
            ? Timestamp.fromDate(fssaiExpiryDate!)
            : null,
        'isYogaInstructor': isYogaInstructor,
        'isNutritionCoach': isNutritionCoach,
        'certifications': certifications,
        'totalMembers': totalMembers,
        'activeMembers': activeMembers,
        'joinedAt': Timestamp.fromDate(joinedAt),
      };
}

class ClubLocationData {
  final double latitude;
  final double longitude;
  final double radiusMeters;
  final String address;

  const ClubLocationData({
    required this.latitude,
    required this.longitude,
    this.radiusMeters = 100,
    required this.address,
  });

  factory ClubLocationData.fromMap(Map<String, dynamic> d) => ClubLocationData(
        latitude: (d['latitude'] ?? 0).toDouble(),
        longitude: (d['longitude'] ?? 0).toDouble(),
        radiusMeters: (d['radiusMeters'] ?? 100).toDouble(),
        address: d['address'] ?? '',
      );

  Map<String, dynamic> toMap() => {
        'latitude': latitude,
        'longitude': longitude,
        'radiusMeters': radiusMeters,
        'address': address,
      };
}
