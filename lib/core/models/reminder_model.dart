import 'package:cloud_firestore/cloud_firestore.dart';

enum ReminderType {
  weightLog,       // Member hasn't logged weight today
  attendance,      // Member missed shake club
  waterIntake,     // Drink water reminder
  mealTime,        // Time to have shake
  fssaiExpiry,     // Coach's food license expiring
  measurementDue,  // Monthly body measurement reminder
  streakAtRisk,    // Member about to break streak
  motivation,      // Coach sends personal motivation
}

enum ReminderStatus { pending, sent, acknowledged, dismissed }

class Reminder {
  final String id;
  final String coachId;
  final String? memberId;   // null = coach's own reminder (e.g. FSSAI)
  final String? memberName;

  final ReminderType type;
  final String title;
  final String message;
  final String? actionLabel;

  final DateTime scheduledAt;
  final DateTime? sentAt;
  final ReminderStatus status;

  // Repeat config
  final bool isRecurring;
  final String? cronExpression; // e.g. "0 8 * * *" = 8 AM daily

  const Reminder({
    required this.id,
    required this.coachId,
    this.memberId,
    this.memberName,
    required this.type,
    required this.title,
    required this.message,
    this.actionLabel,
    required this.scheduledAt,
    this.sentAt,
    this.status = ReminderStatus.pending,
    this.isRecurring = false,
    this.cronExpression,
  });

  factory Reminder.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Reminder(
      id: doc.id,
      coachId: d['coachId'] ?? '',
      memberId: d['memberId'],
      memberName: d['memberName'],
      type: ReminderType.values.firstWhere(
        (e) => e.name == d['type'],
        orElse: () => ReminderType.motivation,
      ),
      title: d['title'] ?? '',
      message: d['message'] ?? '',
      actionLabel: d['actionLabel'],
      scheduledAt: (d['scheduledAt'] as Timestamp).toDate(),
      sentAt: d['sentAt'] != null ? (d['sentAt'] as Timestamp).toDate() : null,
      status: ReminderStatus.values.firstWhere(
        (e) => e.name == d['status'],
        orElse: () => ReminderStatus.pending,
      ),
      isRecurring: d['isRecurring'] ?? false,
      cronExpression: d['cronExpression'],
    );
  }

  Map<String, dynamic> toFirestore() => {
        'coachId': coachId,
        'memberId': memberId,
        'memberName': memberName,
        'type': type.name,
        'title': title,
        'message': message,
        'actionLabel': actionLabel,
        'scheduledAt': Timestamp.fromDate(scheduledAt),
        'sentAt': sentAt != null ? Timestamp.fromDate(sentAt!) : null,
        'status': status.name,
        'isRecurring': isRecurring,
        'cronExpression': cronExpression,
      };

  // Factory helpers for common reminders
  static Reminder weightLogMissed({
    required String coachId,
    required String memberId,
    required String memberName,
  }) =>
      Reminder(
        id: '',
        coachId: coachId,
        memberId: memberId,
        memberName: memberName,
        type: ReminderType.weightLog,
        title: '$memberName hasn\'t logged weight today',
        message:
            'Tap to send a quick motivation message to $memberName and remind them to log.',
        actionLabel: 'Send Nudge',
        scheduledAt: DateTime.now(),
      );

  static Reminder attendanceMissed({
    required String coachId,
    required String memberId,
    required String memberName,
  }) =>
      Reminder(
        id: '',
        coachId: coachId,
        memberId: memberId,
        memberName: memberName,
        type: ReminderType.attendance,
        title: '$memberName missed today\'s session',
        message: 'Check in with $memberName — consistency is key!',
        actionLabel: 'Message Member',
        scheduledAt: DateTime.now(),
      );

  static Reminder fssaiExpirySoon({
    required String coachId,
    required DateTime expiryDate,
  }) =>
      Reminder(
        id: '',
        coachId: coachId,
        type: ReminderType.fssaiExpiry,
        title: 'FSSAI License Expiring Soon',
        message:
            'Your food license expires on ${expiryDate.day}/${expiryDate.month}/${expiryDate.year}. Renew it to stay compliant.',
        actionLabel: 'Renew Now',
        scheduledAt: DateTime.now(),
      );

  static Reminder streakAtRisk({
    required String coachId,
    required String memberId,
    required String memberName,
    required int currentStreak,
  }) =>
      Reminder(
        id: '',
        coachId: coachId,
        memberId: memberId,
        memberName: memberName,
        type: ReminderType.streakAtRisk,
        title: '$memberName\'s $currentStreak-day streak at risk!',
        message:
            '$memberName hasn\'t checked in yet today. Help them protect their streak.',
        actionLabel: 'Remind Them',
        scheduledAt: DateTime.now(),
      );
}
