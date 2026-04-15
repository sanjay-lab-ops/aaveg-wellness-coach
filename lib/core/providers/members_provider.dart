import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aaveg/core/models/attendance_model.dart';
import 'package:aaveg/core/models/member_model.dart';
import 'package:aaveg/core/models/reminder_model.dart';
import 'package:aaveg/core/providers/auth_provider.dart';
import 'package:aaveg/core/services/member_service.dart';

final memberServiceProvider = Provider<MemberService>((ref) => MemberService());

final coachMembersProvider = StreamProvider<List<Member>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value([]);
  return ref.read(memberServiceProvider).watchCoachMembers(user.uid);
});

final todayAttendanceProvider = StreamProvider<List<AttendanceRecord>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value([]);
  return ref.read(memberServiceProvider).watchTodayAttendance(user.uid);
});

final coachRemindersProvider = StreamProvider<List<Reminder>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value([]);
  return ref.read(memberServiceProvider).watchCoachReminders(user.uid);
});
