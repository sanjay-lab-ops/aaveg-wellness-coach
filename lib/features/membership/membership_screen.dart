import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:aaveg/core/constants/app_colors.dart';
import 'package:intl/intl.dart';

class MembershipScreen extends StatefulWidget {
  final String memberId;
  final String memberName;
  const MembershipScreen(
      {super.key, required this.memberId, required this.memberName});

  @override
  State<MembershipScreen> createState() => _MembershipScreenState();
}

class _MembershipScreenState extends State<MembershipScreen> {
  Map<String, dynamic>? _membership;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final snap = await FirebaseFirestore.instance
        .collection('memberships')
        .where('memberId', isEqualTo: widget.memberId)
        .get();
    if (snap.docs.isNotEmpty) {
      setState(() {
        _membership = snap.docs.first.data()
          ..['docId'] = snap.docs.first.id;
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
    }
  }

  Future<void> _createMembership() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final now = DateTime.now();
    final end = now.add(const Duration(days: 30));
    await FirebaseFirestore.instance.collection('memberships').add({
      'memberId': widget.memberId,
      'memberName': widget.memberName,
      'coachId': uid,
      'startDate': Timestamp.fromDate(now),
      'endDate': Timestamp.fromDate(end),
      'feeAmount': 7500,
      'feePaid': true,
      'totalDays': 30,
      'presentDays': 0,
      'leisureDays': 0,
      'sampleDays': 0,
      'absentDays': 0,
      'maxLeisure': 3,
      'maxSample': 3,
      'logs': [],
    });
    _load();
  }

  String _fieldFor(String type) {
    switch (type) {
      case 'present': return 'presentDays';
      case 'leisure': return 'leisureDays';
      case 'sample': return 'sampleDays';
      default: return 'absentDays';
    }
  }

  String? get _todayType {
    final today = DateFormat('dd MMM').format(DateTime.now());
    final logs = List<Map>.from(_membership?['logs'] ?? []);
    final entry = logs.where((l) => l['date'] == today).toList();
    if (entry.isEmpty) return null;
    return entry.last['type'] as String?;
  }

  Future<void> _markDay(String type) async {
    if (_membership == null) return;
    final docId = _membership!['docId'];
    final today = DateFormat('dd MMM').format(DateTime.now());
    final logs = List<Map<String, dynamic>>.from(_membership!['logs'] ?? []);

    // Find if today already has an entry
    final existingIndex = logs.indexWhere((l) => l['date'] == today);
    final updates = <String, dynamic>{};

    if (existingIndex >= 0) {
      final existingType = logs[existingIndex]['type'] as String;
      if (existingType == type) {
        // Same type tapped again — no change
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Already marked as $type for today'), duration: const Duration(seconds: 1)));
        return;
      }
      // Different type — undo previous, apply new
      updates[_fieldFor(existingType)] = FieldValue.increment(-1);
      logs[existingIndex] = {'date': today, 'type': type};
    } else {
      logs.add({'date': today, 'type': type});
    }

    updates[_fieldFor(type)] = FieldValue.increment(1);
    updates['logs'] = logs;

    await FirebaseFirestore.instance.collection('memberships').doc(docId).update(updates);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('${widget.memberName} — Membership'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _membership == null
              ? _noMembership()
              : _membershipView(),
    );
  }

  Widget _noMembership() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.card_membership,
                size: 64, color: AppColors.textSecondary),
            const SizedBox(height: 16),
            const Text('No active membership',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 8),
            const Text(
                '₹7500 / 30 days plan\n3 leisure days + 3 sample days allowed',
                textAlign: TextAlign.center,
                style:
                    TextStyle(color: AppColors.textSecondary, height: 1.5)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _createMembership,
              icon: const Icon(Icons.add_card),
              label: const Text('Start 30-Day Membership (₹7500)'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _membershipView() {
    final m = _membership!;
    final start = (m['startDate'] as Timestamp).toDate();
    final end = (m['endDate'] as Timestamp).toDate();
    final now = DateTime.now();
    final daysLeft = end.difference(now).inDays.clamp(0, 30);
    final present = (m['presentDays'] ?? 0) as int;
    final leisure = (m['leisureDays'] ?? 0) as int;
    final sample = (m['sampleDays'] ?? 0) as int;
    final absent = (m['absentDays'] ?? 0) as int;
    final logs = List<Map>.from(m['logs'] ?? []);
    // Count unique days only
    final uniqueDays = logs.map((l) => l['date']).toSet().length;
    final total = uniqueDays.clamp(0, 30);
    final progress = (total / 30).clamp(0.0, 1.0);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('30-Day Membership',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16)),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text('₹${m['feeAmount']}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                    '${DateFormat('dd MMM').format(start)} → ${DateFormat('dd MMM yyyy').format(end)}',
                    style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 10,
                    backgroundColor: Colors.white.withOpacity(0.3),
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Day $total of 30',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12)),
                    Text('$daysLeft days left',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Stats row
          Row(
            children: [
              _statBox('✅ Present', present, 30, AppColors.success),
              const SizedBox(width: 8),
              _statBox('🏖️ Leisure', leisure, m['maxLeisure'], AppColors.info),
              const SizedBox(width: 8),
              _statBox('🧪 Sample', sample, m['maxSample'], AppColors.accent),
              const SizedBox(width: 8),
              _statBox('❌ Absent', absent, null, AppColors.error),
            ],
          ),
          const SizedBox(height: 20),

          // Today's attendance
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Mark Today',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary)),
              if (_todayType != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.success.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.success.withOpacity(0.4)),
                  ),
                  child: Text('Today: ${_todayType![0].toUpperCase()}${_todayType!.substring(1)}',
                      style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w600, fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                  child: _markBtn('✅ Present', AppColors.success,
                      () => _markDay('present'), selected: _todayType == 'present')),
              const SizedBox(width: 8),
              Expanded(
                  child: _markBtn('🏖️ Leisure', AppColors.info,
                      () => _markDay('leisure'),
                      selected: _todayType == 'leisure',
                      disabled: leisure >= (m['maxLeisure'] ?? 3) && _todayType != 'leisure')),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                  child: _markBtn('🧪 Sample', AppColors.accent,
                      () => _markDay('sample'),
                      selected: _todayType == 'sample',
                      disabled: sample >= (m['maxSample'] ?? 3) && _todayType != 'sample')),
              const SizedBox(width: 8),
              Expanded(
                  child: _markBtn('❌ Absent', AppColors.error,
                      () => _markDay('absent'), selected: _todayType == 'absent')),
            ],
          ),
          const SizedBox(height: 20),

          // Log history
          if (logs.isNotEmpty) ...[
            const Text('Attendance Log',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 10),
            ...logs.reversed.take(10).map((log) => Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(log['date'] ?? '',
                          style: const TextStyle(
                              color: AppColors.textSecondary)),
                      _typeChip(log['type'] ?? ''),
                    ],
                  ),
                )),
          ],
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _statBox(String label, int value, int? max, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Text('$value${max != null ? '/$max' : ''}',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: color)),
            const SizedBox(height: 2),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 10, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  Widget _markBtn(String label, Color color, VoidCallback onTap,
      {bool disabled = false, bool selected = false}) {
    return ElevatedButton(
      onPressed: disabled ? null : onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: disabled
            ? Colors.grey.shade300
            : selected
                ? color
                : color.withOpacity(0.15),
        foregroundColor: disabled
            ? Colors.grey
            : selected
                ? Colors.white
                : color,
        padding: const EdgeInsets.symmetric(vertical: 14),
        elevation: selected ? 3 : 0,
        side: selected ? null : BorderSide(color: color.withOpacity(0.4)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }

  Widget _typeChip(String type) {
    final colors = {
      'present': AppColors.success,
      'leisure': AppColors.info,
      'sample': AppColors.accent,
      'absent': AppColors.error,
    };
    final labels = {
      'present': '✅ Present',
      'leisure': '🏖️ Leisure',
      'sample': '🧪 Sample',
      'absent': '❌ Absent',
    };
    final color = colors[type] ?? AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(labels[type] ?? type,
          style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 12)),
    );
  }
}
