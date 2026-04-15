import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/member_model.dart';
import '../models/weight_log_model.dart';
import '../models/attendance_model.dart';
import '../models/reminder_model.dart';

class MemberService {
  final _db = FirebaseFirestore.instance;

  CollectionReference get _members => _db.collection('members');
  CollectionReference get _weightLogs => _db.collection('weight_logs');
  CollectionReference get _attendance => _db.collection('attendance');
  CollectionReference get _reminders => _db.collection('reminders');

  // ───── Members ─────

  Stream<List<Member>> watchCoachMembers(String coachId) {
    return _members
        .where('coachId', isEqualTo: coachId)
        .snapshots()
        .map((s) {
          final list = s.docs.map(Member.fromFirestore).toList();
          list.sort((a, b) => a.name.compareTo(b.name));
          return list;
        });
  }

  Future<Member?> getMember(String memberId) async {
    final doc = await _members.doc(memberId).get();
    if (!doc.exists) return null;
    return Member.fromFirestore(doc);
  }

  Future<String> addMember(Member member) async {
    final ref = await _members.add(member.toFirestore());
    return ref.id;
  }

  Future<void> updateMember(Member member) async {
    await _members.doc(member.id).update(member.toFirestore());
  }

  Future<void> updateCurrentWeight(String memberId, double weight) async {
    final now = DateTime.now();
    await _members.doc(memberId).update({
      'currentWeight': weight,
      'lastLogDate': Timestamp.fromDate(now),
    });
  }

  Future<void> incrementStreak(String memberId) async {
    final doc = await _members.doc(memberId).get();
    final current = (doc.data() as Map)['currentStreak'] ?? 0;
    final longest = (doc.data() as Map)['longestStreak'] ?? 0;
    final newStreak = current + 1;
    await _members.doc(memberId).update({
      'currentStreak': newStreak,
      'longestStreak': newStreak > longest ? newStreak : longest,
      'totalAttendance': FieldValue.increment(1),
    });
  }

  Future<void> resetStreak(String memberId) async {
    await _members.doc(memberId).update({'currentStreak': 0});
  }

  // ───── Weight Logs ─────

  Future<void> addWeightLog(WeightLog log) async {
    final ref = await _weightLogs.add(log.toFirestore());
    // Also update member's current weight
    await updateCurrentWeight(log.memberId, log.weight);
  }

  Stream<List<WeightLog>> watchMemberWeightLogs(
    String memberId, {
    int limitDays = 30,
  }) {
    // Note: avoid compound where+orderBy to prevent Firestore index errors
    // Sort in memory after fetching
    final since = DateTime.now().subtract(Duration(days: limitDays));
    return _weightLogs
        .where('memberId', isEqualTo: memberId)
        .limit(50)
        .snapshots()
        .map((s) {
          final logs = s.docs.map(WeightLog.fromFirestore).toList();
          final filtered = logs.where((l) => l.loggedAt.isAfter(since)).toList();
          filtered.sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
          return filtered;
        });
  }

  Future<List<WeightLog>> getMemberWeightLogs(
    String memberId, {
    int limitDays = 30,
  }) async {
    final since = DateTime.now().subtract(Duration(days: limitDays));
    final snap = await _weightLogs
        .where('memberId', isEqualTo: memberId)
        .where('loggedAt', isGreaterThan: Timestamp.fromDate(since))
        .orderBy('loggedAt', descending: true)
        .get();
    return snap.docs.map(WeightLog.fromFirestore).toList();
  }

  // ───── Attendance ─────

  Future<void> markAttendance(AttendanceRecord record) async {
    // Check if already marked today
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final existing = await _attendance
        .where('memberId', isEqualTo: record.memberId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('date', isLessThan: Timestamp.fromDate(endOfDay))
        .get();

    if (existing.docs.isNotEmpty) {
      // Update existing
      await _attendance.doc(existing.docs.first.id).update(record.toFirestore());
    } else {
      // Create new
      await _attendance.add(record.toFirestore());
      if (record.status == AttendanceStatus.present) {
        await incrementStreak(record.memberId);
      }
    }
  }

  Stream<List<AttendanceRecord>> watchTodayAttendance(String coachId) {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return _attendance
        .where('coachId', isEqualTo: coachId)
        .snapshots()
        .map((s) {
          return s.docs
              .map(AttendanceRecord.fromFirestore)
              .where((r) =>
                  r.date.isAfter(startOfDay) && r.date.isBefore(endOfDay))
              .toList();
        });
  }

  Future<List<AttendanceRecord>> getMemberAttendance(
    String memberId, {
    int limitDays = 30,
  }) async {
    final since = DateTime.now().subtract(Duration(days: limitDays));
    final snap = await _attendance
        .where('memberId', isEqualTo: memberId)
        .where('date', isGreaterThan: Timestamp.fromDate(since))
        .orderBy('date', descending: true)
        .get();
    return snap.docs.map(AttendanceRecord.fromFirestore).toList();
  }

  // ───── Reminders / Coach Nudges ─────

  Future<void> createReminder(Reminder reminder) async {
    await _reminders.add(reminder.toFirestore());
  }

  Stream<List<Reminder>> watchCoachReminders(String coachId) {
    return _reminders
        .where('coachId', isEqualTo: coachId)
        .where('status', whereIn: ['pending', 'sent'])
        .snapshots()
        .map((s) {
          final list = s.docs.map(Reminder.fromFirestore).toList();
          list.sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
          return list;
        });
  }

  Future<void> dismissReminder(String reminderId) async {
    await _reminders.doc(reminderId).update({'status': 'dismissed'});
  }

  /// Checks all active members and creates reminders for those who haven't
  /// logged weight or attended today. Called after club session ends.
  Future<void> generateDailyReminders({
    required String coachId,
    required List<Member> activeMembers,
    required List<String> presentMemberIds,
    required List<String> loggedMemberIds,
  }) async {
    final batch = _db.batch();

    for (final member in activeMembers) {
      // Attendance reminder
      if (!presentMemberIds.contains(member.id)) {
        final reminder = member.currentStreak >= 3
            ? Reminder.streakAtRisk(
                coachId: coachId,
                memberId: member.id,
                memberName: member.name,
                currentStreak: member.currentStreak,
              )
            : Reminder.attendanceMissed(
                coachId: coachId,
                memberId: member.id,
                memberName: member.name,
              );
        final ref = _reminders.doc();
        batch.set(ref, reminder.toFirestore());
      }

      // Weight log reminder
      if (!loggedMemberIds.contains(member.id)) {
        final reminder = Reminder.weightLogMissed(
          coachId: coachId,
          memberId: member.id,
          memberName: member.name,
        );
        final ref = _reminders.doc();
        batch.set(ref, reminder.toFirestore());
      }
    }

    await batch.commit();
  }
}
