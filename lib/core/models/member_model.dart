import 'package:cloud_firestore/cloud_firestore.dart';

enum WeightGoal { loss, gain, maintenance }

enum MemberStatus { active, inactive, paused, pending }

class Member {
  final String id;
  final String coachId;
  final String name;
  final String phone;
  final String? email;
  final String? photoUrl;
  final int age;
  final String gender;
  final double heightCm;

  // Weight goals
  final double startWeight;
  final double targetWeight;
  final double currentWeight;
  final WeightGoal weightGoal;

  // Status
  final MemberStatus status;
  final DateTime joinedAt;
  final DateTime? lastLogDate;

  // Streaks
  final int currentStreak;
  final int longestStreak;
  final int totalAttendance;

  // Herbalife plan
  final String? nutritionPlanId;
  final List<String> herbalifePProducts; // products assigned

  // Notes from coach
  final String? coachNotes;
  final String? healthConditions;

  const Member({
    required this.id,
    required this.coachId,
    required this.name,
    required this.phone,
    this.email,
    this.photoUrl,
    required this.age,
    required this.gender,
    required this.heightCm,
    required this.startWeight,
    required this.targetWeight,
    required this.currentWeight,
    required this.weightGoal,
    this.status = MemberStatus.active,
    required this.joinedAt,
    this.lastLogDate,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.totalAttendance = 0,
    this.nutritionPlanId,
    this.herbalifePProducts = const [],
    this.coachNotes,
    this.healthConditions,
  });

  double get bmi => currentWeight / ((heightCm / 100) * (heightCm / 100));

  double get weightToLose => (currentWeight - targetWeight).abs();

  double get progressPercent {
    if (startWeight == targetWeight) return 100;
    final total = (startWeight - targetWeight).abs();
    final done = (startWeight - currentWeight).abs();
    return (done / total * 100).clamp(0, 100);
  }

  bool get hasLoggedToday {
    if (lastLogDate == null) return false;
    final now = DateTime.now();
    return lastLogDate!.year == now.year &&
        lastLogDate!.month == now.month &&
        lastLogDate!.day == now.day;
  }

  String get bmiCategory {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Normal';
    if (bmi < 30) return 'Overweight';
    return 'Obese';
  }

  factory Member.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Member(
      id: doc.id,
      coachId: data['coachId'] ?? '',
      name: data['name'] ?? '',
      phone: data['phone'] ?? '',
      email: data['email'],
      photoUrl: data['photoUrl'],
      age: data['age'] ?? 0,
      gender: data['gender'] ?? 'Male',
      heightCm: (data['heightCm'] ?? 160).toDouble(),
      startWeight: (data['startWeight'] ?? 0).toDouble(),
      targetWeight: (data['targetWeight'] ?? 0).toDouble(),
      currentWeight: (data['currentWeight'] ?? 0).toDouble(),
      weightGoal: WeightGoal.values.firstWhere(
        (e) => e.name == data['weightGoal'],
        orElse: () => WeightGoal.loss,
      ),
      status: MemberStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => MemberStatus.active,
      ),
      joinedAt: data['joinedAt'] != null
          ? (data['joinedAt'] as Timestamp).toDate()
          : DateTime.now(),
      lastLogDate: data['lastLogDate'] != null
          ? (data['lastLogDate'] as Timestamp).toDate()
          : null,
      currentStreak: data['currentStreak'] ?? 0,
      longestStreak: data['longestStreak'] ?? 0,
      totalAttendance: data['totalAttendance'] ?? 0,
      nutritionPlanId: data['nutritionPlanId'],
      herbalifePProducts: List<String>.from(data['herbalifePProducts'] ?? []),
      coachNotes: data['coachNotes'],
      healthConditions: data['healthConditions'],
    );
  }

  Map<String, dynamic> toFirestore() => {
        'coachId': coachId,
        'name': name,
        'phone': phone,
        'email': email,
        'photoUrl': photoUrl,
        'age': age,
        'gender': gender,
        'heightCm': heightCm,
        'startWeight': startWeight,
        'targetWeight': targetWeight,
        'currentWeight': currentWeight,
        'weightGoal': weightGoal.name,
        'status': status.name,
        'joinedAt': Timestamp.fromDate(joinedAt),
        'lastLogDate':
            lastLogDate != null ? Timestamp.fromDate(lastLogDate!) : null,
        'currentStreak': currentStreak,
        'longestStreak': longestStreak,
        'totalAttendance': totalAttendance,
        'nutritionPlanId': nutritionPlanId,
        'herbalifePProducts': herbalifePProducts,
        'coachNotes': coachNotes,
        'healthConditions': healthConditions,
      };

  Member copyWith({
    String? name,
    String? phone,
    String? email,
    String? photoUrl,
    int? age,
    String? gender,
    double? heightCm,
    double? startWeight,
    double? targetWeight,
    double? currentWeight,
    WeightGoal? weightGoal,
    MemberStatus? status,
    DateTime? lastLogDate,
    int? currentStreak,
    int? longestStreak,
    int? totalAttendance,
    String? nutritionPlanId,
    List<String>? herbalifePProducts,
    String? coachNotes,
    String? healthConditions,
  }) {
    return Member(
      id: id,
      coachId: coachId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      heightCm: heightCm ?? this.heightCm,
      startWeight: startWeight ?? this.startWeight,
      targetWeight: targetWeight ?? this.targetWeight,
      currentWeight: currentWeight ?? this.currentWeight,
      weightGoal: weightGoal ?? this.weightGoal,
      status: status ?? this.status,
      joinedAt: joinedAt,
      lastLogDate: lastLogDate ?? this.lastLogDate,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      totalAttendance: totalAttendance ?? this.totalAttendance,
      nutritionPlanId: nutritionPlanId ?? this.nutritionPlanId,
      herbalifePProducts: herbalifePProducts ?? this.herbalifePProducts,
      coachNotes: coachNotes ?? this.coachNotes,
      healthConditions: healthConditions ?? this.healthConditions,
    );
  }
}
