import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:aaveg/core/constants/app_colors.dart';
import 'package:aaveg/core/models/attendance_model.dart';
import 'package:aaveg/core/services/gps_attendance_service.dart';
import 'package:aaveg/core/models/coach_model.dart';
import 'package:intl/intl.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final _gpsService = GpsAttendanceService();

  bool _verifying = false;
  bool _loadingMembers = true;
  bool _submitting = false;
  GpsAttendanceResult? _gpsResult;
  final Set<String> _presentIds = {};

  List<Map<String, String>> _members = [];

  // Club location — loaded from coach's Firestore doc, fallback to default
  ClubLocationData _clubLocation = const ClubLocationData(
    latitude: 12.9716,
    longitude: 77.5946,
    radiusMeters: 150,
    address: 'Shake Club',
  );

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _loadingMembers = false);
      return;
    }

    // Load coach profile for club location
    final coachSnap = await FirebaseFirestore.instance
        .collection('coaches')
        .doc(uid)
        .get();
    if (coachSnap.exists) {
      final data = coachSnap.data()!;
      if (data['clubLat'] != null && data['clubLng'] != null) {
        _clubLocation = ClubLocationData(
          latitude: (data['clubLat'] as num).toDouble(),
          longitude: (data['clubLng'] as num).toDouble(),
          radiusMeters: (data['clubRadiusMeters'] as num?)?.toDouble() ?? 150,
          address: data['clubAddress'] ?? 'Shake Club',
        );
      }
    }

    // Load real members from Firestore
    final snap = await FirebaseFirestore.instance
        .collection('members')
        .where('coachId', isEqualTo: uid)
        .where('status', isEqualTo: 'active')
        .get();

    setState(() {
      _members = snap.docs.map((d) {
        final data = d.data();
        return {
          'id': d.id,
          'name': (data['name'] ?? 'Unknown') as String,
          'phone': (data['phone'] ?? '') as String,
        };
      }).toList();
      _loadingMembers = false;
    });
  }

  Future<void> _verifyGps() async {
    setState(() => _verifying = true);
    final result =
        await _gpsService.verifyMemberAtClub(clubLocation: _clubLocation);
    setState(() {
      _gpsResult = result;
      _verifying = false;
    });
  }

  void _toggleMember(String id) {
    setState(() {
      if (_presentIds.contains(id)) {
        _presentIds.remove(id);
      } else {
        _presentIds.add(id);
      }
    });
  }

  void _markAll(bool present) {
    setState(() {
      if (present) {
        _presentIds.addAll(_members.map((m) => m['id']!));
      } else {
        _presentIds.clear();
      }
    });
  }

  Future<void> _submitAttendance() async {
    if (_members.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No members to mark attendance for')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'unknown';
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final todayStr = DateFormat('yyyy-MM-dd').format(today);
      final batch = FirebaseFirestore.instance.batch();

      for (final member in _members) {
        final memberId = member['id']!;
        final isPresent = _presentIds.contains(memberId);
        final docRef = FirebaseFirestore.instance
            .collection('attendance')
            .doc('${memberId}_$todayStr');

        batch.set(docRef, {
          'memberId': memberId,
          'memberName': member['name'],
          'coachId': uid,
          'date': Timestamp.fromDate(today),
          'dateStr': todayStr,
          'status': isPresent ? 'present' : 'absent',
          'method': 'manual',
          'gpsVerified': _gpsResult?.isAtClub ?? false,
          'markedAt': Timestamp.now(),
        }, SetOptions(merge: true));
      }

      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '✅ Saved! ${_presentIds.length} present, ${_members.length - _presentIds.length} absent.'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving attendance: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
    setState(() => _submitting = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Shake Club Attendance',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (!_loadingMembers && _members.isNotEmpty)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.white),
              onSelected: (v) {
                if (v == 'all') _markAll(true);
                if (v == 'none') _markAll(false);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'all', child: Text('Mark All Present')),
                PopupMenuItem(value: 'none', child: Text('Clear All')),
              ],
            ),
        ],
      ),
      body: _loadingMembers
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _GpsBanner(
                  verifying: _verifying,
                  result: _gpsResult,
                  clubAddress: _clubLocation.address,
                  onVerify: _verifyGps,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      Text(
                        _members.isEmpty
                            ? 'No active members'
                            : 'Members (${_members.length})',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppColors.textPrimary),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_presentIds.length} / ${_members.length} present',
                          style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                              fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_members.isEmpty)
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.group_off,
                              size: 56, color: AppColors.textHint),
                          const SizedBox(height: 12),
                          const Text(
                            'No active members found.\nAdd members first from the Members tab.',
                            textAlign: TextAlign.center,
                            style:
                                TextStyle(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _members.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final m = _members[i];
                        final isPresent = _presentIds.contains(m['id']);
                        return _MemberAttendanceTile(
                          name: m['name']!,
                          isPresent: isPresent,
                          onToggle: () => _toggleMember(m['id']!),
                        );
                      },
                    ),
                  ),
                _SubmitBar(
                  presentCount: _presentIds.length,
                  totalCount: _members.length,
                  submitting: _submitting,
                  onSubmit: _submitAttendance,
                ),
              ],
            ),
    );
  }
}

// ── GPS Banner ───────────────────────────────────────────────────────────────
class _GpsBanner extends StatelessWidget {
  final bool verifying;
  final GpsAttendanceResult? result;
  final String clubAddress;
  final VoidCallback onVerify;

  const _GpsBanner({
    required this.verifying,
    required this.result,
    required this.clubAddress,
    required this.onVerify,
  });

  @override
  Widget build(BuildContext context) {
    Color bg = AppColors.info.withOpacity(0.1);
    Color border = AppColors.info;
    IconData icon = Icons.location_searching;
    String message = 'Tap to verify you\'re at $clubAddress';

    if (result != null) {
      bg = result!.isAtClub
          ? AppColors.success.withOpacity(0.1)
          : AppColors.error.withOpacity(0.1);
      border = result!.isAtClub ? AppColors.success : AppColors.error;
      icon = result!.isAtClub ? Icons.location_on : Icons.location_off;
      message = result!.message;
    }

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Icon(icon, color: border),
          const SizedBox(width: 10),
          Expanded(
            child: verifying
                ? const Text('Getting your location...')
                : Text(message, style: TextStyle(color: border)),
          ),
          if (!verifying)
            TextButton(
              onPressed: onVerify,
              child: Text(
                result == null ? 'Verify GPS' : 'Re-verify',
                style:
                    TextStyle(color: border, fontWeight: FontWeight.bold),
              ),
            )
          else
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
        ],
      ),
    );
  }
}

// ── Member Tile ──────────────────────────────────────────────────────────────
class _MemberAttendanceTile extends StatelessWidget {
  final String name;
  final bool isPresent;
  final VoidCallback onToggle;

  const _MemberAttendanceTile({
    required this.name,
    required this.isPresent,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isPresent
              ? AppColors.success.withOpacity(0.08)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isPresent ? AppColors.success : AppColors.cardBorder,
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: isPresent
                  ? AppColors.success.withOpacity(0.2)
                  : AppColors.background,
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: TextStyle(
                    color: isPresent
                        ? AppColors.success
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(name,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color:
                    isPresent ? AppColors.success : AppColors.background,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isPresent ? 'Present' : 'Absent',
                style: TextStyle(
                    color: isPresent
                        ? Colors.white
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Submit Bar ───────────────────────────────────────────────────────────────
class _SubmitBar extends StatelessWidget {
  final int presentCount;
  final int totalCount;
  final bool submitting;
  final VoidCallback onSubmit;

  const _SubmitBar({
    required this.presentCount,
    required this.totalCount,
    required this.submitting,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black12,
              blurRadius: 8,
              offset: Offset(0, -2))
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: submitting ? null : onSubmit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
          child: submitting
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2),
                )
              : Text(
                  'Save Attendance ($presentCount / $totalCount)',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16),
                ),
        ),
      ),
    );
  }
}
