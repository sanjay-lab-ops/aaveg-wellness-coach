import 'dart:math';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/attendance_model.dart';
import '../models/coach_model.dart';

class GpsAttendanceResult {
  final bool isAtClub;
  final double distanceMeters;
  final double memberLat;
  final double memberLng;
  final String message;

  const GpsAttendanceResult({
    required this.isAtClub,
    required this.distanceMeters,
    required this.memberLat,
    required this.memberLng,
    required this.message,
  });
}

class GpsAttendanceService {
  /// Get current position of member device
  Future<Position?> getCurrentPosition() async {
    final permission = await Permission.location.request();
    if (!permission.isGranted) return null;

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  /// Verify if member is within club geofence
  Future<GpsAttendanceResult> verifyMemberAtClub({
    required ClubLocationData clubLocation,
  }) async {
    final position = await getCurrentPosition();

    if (position == null) {
      return const GpsAttendanceResult(
        isAtClub: false,
        distanceMeters: 0,
        memberLat: 0,
        memberLng: 0,
        message: 'Unable to get your location. Please enable GPS.',
      );
    }

    final distance = _calculateDistance(
      position.latitude,
      position.longitude,
      clubLocation.latitude,
      clubLocation.longitude,
    );

    final isAtClub = distance <= clubLocation.radiusMeters;

    return GpsAttendanceResult(
      isAtClub: isAtClub,
      distanceMeters: distance,
      memberLat: position.latitude,
      memberLng: position.longitude,
      message: isAtClub
          ? 'You are at the club. Attendance marked!'
          : 'You are ${distance.toStringAsFixed(0)}m away from the club.',
    );
  }

  /// Calculate distance between two coords using Haversine formula
  double _calculateDistance(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const R = 6371000.0; // Earth radius in meters
    final dLat = _toRad(lat2 - lat1);
    final dLng = _toRad(lng2 - lng1);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRad(lat1)) * cos(_toRad(lat2)) * sin(dLng / 2) * sin(dLng / 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  double _toRad(double deg) => deg * pi / 180;

  /// Mark club location using coach's current GPS
  Future<ClubLocationData?> captureClubLocation({
    required String address,
    double radiusMeters = 100,
  }) async {
    final position = await getCurrentPosition();
    if (position == null) return null;

    return ClubLocationData(
      latitude: position.latitude,
      longitude: position.longitude,
      radiusMeters: radiusMeters,
      address: address,
    );
  }

  /// Build an AttendanceRecord from GPS result
  AttendanceRecord buildAttendanceRecord({
    required String memberId,
    required String coachId,
    required String memberName,
    required GpsAttendanceResult gpsResult,
    bool shakeConsumed = false,
    List<String> productsConsumed = const [],
    String? sessionId,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return AttendanceRecord(
      id: '',
      memberId: memberId,
      coachId: coachId,
      memberName: memberName,
      date: today,
      checkInTime: now,
      status: gpsResult.isAtClub
          ? AttendanceStatus.present
          : AttendanceStatus.absent,
      method: AttendanceMethod.gps,
      memberLat: gpsResult.memberLat,
      memberLng: gpsResult.memberLng,
      distanceFromClubMeters: gpsResult.distanceMeters,
      gpsVerified: gpsResult.isAtClub,
      sessionId: sessionId,
      shakeConsumed: shakeConsumed,
      productsConsumed: productsConsumed,
    );
  }
}
