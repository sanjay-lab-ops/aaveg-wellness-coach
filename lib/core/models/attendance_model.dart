import 'package:cloud_firestore/cloud_firestore.dart';

enum AttendanceStatus { present, absent, late }

enum AttendanceMethod { gps, manual, qrCode }

class ClubLocation {
  final double latitude;
  final double longitude;
  final double radiusMeters; // GPS geofence radius
  final String address;
  final String name;

  const ClubLocation({
    required this.latitude,
    required this.longitude,
    this.radiusMeters = 100,
    required this.address,
    required this.name,
  });

  factory ClubLocation.fromMap(Map<String, dynamic> d) => ClubLocation(
        latitude: (d['latitude'] ?? 0).toDouble(),
        longitude: (d['longitude'] ?? 0).toDouble(),
        radiusMeters: (d['radiusMeters'] ?? 100).toDouble(),
        address: d['address'] ?? '',
        name: d['name'] ?? '',
      );

  Map<String, dynamic> toMap() => {
        'latitude': latitude,
        'longitude': longitude,
        'radiusMeters': radiusMeters,
        'address': address,
        'name': name,
      };
}

class AttendanceRecord {
  final String id;
  final String memberId;
  final String coachId;
  final String memberName;
  final DateTime date;
  final DateTime? checkInTime;
  final AttendanceStatus status;
  final AttendanceMethod method;

  // GPS data
  final double? memberLat;
  final double? memberLng;
  final double? distanceFromClubMeters;
  final bool gpsVerified;

  // Session data
  final String? sessionId;
  final String? notes;

  // Shake / product consumed
  final bool shakeConsumed;
  final List<String> productsConsumed;

  const AttendanceRecord({
    required this.id,
    required this.memberId,
    required this.coachId,
    required this.memberName,
    required this.date,
    this.checkInTime,
    required this.status,
    required this.method,
    this.memberLat,
    this.memberLng,
    this.distanceFromClubMeters,
    this.gpsVerified = false,
    this.sessionId,
    this.notes,
    this.shakeConsumed = false,
    this.productsConsumed = const [],
  });

  factory AttendanceRecord.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return AttendanceRecord(
      id: doc.id,
      memberId: d['memberId'] ?? '',
      coachId: d['coachId'] ?? '',
      memberName: d['memberName'] ?? '',
      date: (d['date'] as Timestamp).toDate(),
      checkInTime: d['checkInTime'] != null
          ? (d['checkInTime'] as Timestamp).toDate()
          : null,
      status: AttendanceStatus.values.firstWhere(
        (e) => e.name == d['status'],
        orElse: () => AttendanceStatus.present,
      ),
      method: AttendanceMethod.values.firstWhere(
        (e) => e.name == d['method'],
        orElse: () => AttendanceMethod.manual,
      ),
      memberLat: d['memberLat']?.toDouble(),
      memberLng: d['memberLng']?.toDouble(),
      distanceFromClubMeters: d['distanceFromClubMeters']?.toDouble(),
      gpsVerified: d['gpsVerified'] ?? false,
      sessionId: d['sessionId'],
      notes: d['notes'],
      shakeConsumed: d['shakeConsumed'] ?? false,
      productsConsumed: List<String>.from(d['productsConsumed'] ?? []),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'memberId': memberId,
        'coachId': coachId,
        'memberName': memberName,
        'date': Timestamp.fromDate(date),
        'checkInTime':
            checkInTime != null ? Timestamp.fromDate(checkInTime!) : null,
        'status': status.name,
        'method': method.name,
        'memberLat': memberLat,
        'memberLng': memberLng,
        'distanceFromClubMeters': distanceFromClubMeters,
        'gpsVerified': gpsVerified,
        'sessionId': sessionId,
        'notes': notes,
        'shakeConsumed': shakeConsumed,
        'productsConsumed': productsConsumed,
      };
}

class ClubSession {
  final String id;
  final String coachId;
  final DateTime date;
  final DateTime startTime;
  final DateTime? endTime;
  final int totalPresent;
  final int totalAbsent;
  final List<String> presentMemberIds;
  final String? sessionNotes;
  final String? photoUrl;

  const ClubSession({
    required this.id,
    required this.coachId,
    required this.date,
    required this.startTime,
    this.endTime,
    this.totalPresent = 0,
    this.totalAbsent = 0,
    this.presentMemberIds = const [],
    this.sessionNotes,
    this.photoUrl,
  });

  factory ClubSession.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return ClubSession(
      id: doc.id,
      coachId: d['coachId'] ?? '',
      date: (d['date'] as Timestamp).toDate(),
      startTime: (d['startTime'] as Timestamp).toDate(),
      endTime:
          d['endTime'] != null ? (d['endTime'] as Timestamp).toDate() : null,
      totalPresent: d['totalPresent'] ?? 0,
      totalAbsent: d['totalAbsent'] ?? 0,
      presentMemberIds: List<String>.from(d['presentMemberIds'] ?? []),
      sessionNotes: d['sessionNotes'],
      photoUrl: d['photoUrl'],
    );
  }

  Map<String, dynamic> toFirestore() => {
        'coachId': coachId,
        'date': Timestamp.fromDate(date),
        'startTime': Timestamp.fromDate(startTime),
        'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
        'totalPresent': totalPresent,
        'totalAbsent': totalAbsent,
        'presentMemberIds': presentMemberIds,
        'sessionNotes': sessionNotes,
        'photoUrl': photoUrl,
      };
}
