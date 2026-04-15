import 'package:cloud_firestore/cloud_firestore.dart';

class WeightLog {
  final String id;
  final String memberId;
  final String coachId;
  final DateTime loggedAt;

  // Primary metrics
  final double weight; // kg
  final double? bodyFatPercent;
  final double? muscleMassKg;
  final double? waterPercent;
  final double? boneMassKg;
  final double? visceralFat;

  // Body measurements (cm)
  final double? chest;
  final double? waist;
  final double? hips;
  final double? leftArm;
  final double? rightArm;
  final double? leftThigh;
  final double? rightThigh;

  // Daily habits
  final double? waterIntakeLiters;
  final int? sleepHours;
  final int? stepsCount;
  final String? mood; // great, good, okay, bad
  final int? energyLevel; // 1-5

  // Photo
  final String? progressPhotoUrl;

  // Notes
  final String? notes;

  // Whether logged by coach or self
  final bool loggedByCoach;

  const WeightLog({
    required this.id,
    required this.memberId,
    required this.coachId,
    required this.loggedAt,
    required this.weight,
    this.bodyFatPercent,
    this.muscleMassKg,
    this.waterPercent,
    this.boneMassKg,
    this.visceralFat,
    this.chest,
    this.waist,
    this.hips,
    this.leftArm,
    this.rightArm,
    this.leftThigh,
    this.rightThigh,
    this.waterIntakeLiters,
    this.sleepHours,
    this.stepsCount,
    this.mood,
    this.energyLevel,
    this.progressPhotoUrl,
    this.notes,
    this.loggedByCoach = false,
  });

  double bmi(double heightCm) => weight / ((heightCm / 100) * (heightCm / 100));

  factory WeightLog.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return WeightLog(
      id: doc.id,
      memberId: d['memberId'] ?? '',
      coachId: d['coachId'] ?? '',
      loggedAt: (d['loggedAt'] as Timestamp).toDate(),
      weight: (d['weight'] ?? 0).toDouble(),
      bodyFatPercent: d['bodyFatPercent']?.toDouble(),
      muscleMassKg: d['muscleMassKg']?.toDouble(),
      waterPercent: d['waterPercent']?.toDouble(),
      boneMassKg: d['boneMassKg']?.toDouble(),
      visceralFat: d['visceralFat']?.toDouble(),
      chest: d['chest']?.toDouble(),
      waist: d['waist']?.toDouble(),
      hips: d['hips']?.toDouble(),
      leftArm: d['leftArm']?.toDouble(),
      rightArm: d['rightArm']?.toDouble(),
      leftThigh: d['leftThigh']?.toDouble(),
      rightThigh: d['rightThigh']?.toDouble(),
      waterIntakeLiters: d['waterIntakeLiters']?.toDouble(),
      sleepHours: d['sleepHours'],
      stepsCount: d['stepsCount'],
      mood: d['mood'],
      energyLevel: d['energyLevel'],
      progressPhotoUrl: d['progressPhotoUrl'],
      notes: d['notes'],
      loggedByCoach: d['loggedByCoach'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'memberId': memberId,
        'coachId': coachId,
        'loggedAt': Timestamp.fromDate(loggedAt),
        'weight': weight,
        'bodyFatPercent': bodyFatPercent,
        'muscleMassKg': muscleMassKg,
        'waterPercent': waterPercent,
        'boneMassKg': boneMassKg,
        'visceralFat': visceralFat,
        'chest': chest,
        'waist': waist,
        'hips': hips,
        'leftArm': leftArm,
        'rightArm': rightArm,
        'leftThigh': leftThigh,
        'rightThigh': rightThigh,
        'waterIntakeLiters': waterIntakeLiters,
        'sleepHours': sleepHours,
        'stepsCount': stepsCount,
        'mood': mood,
        'energyLevel': energyLevel,
        'progressPhotoUrl': progressPhotoUrl,
        'notes': notes,
        'loggedByCoach': loggedByCoach,
      };
}
