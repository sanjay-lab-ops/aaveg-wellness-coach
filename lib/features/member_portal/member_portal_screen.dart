import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:aaveg/core/constants/app_colors.dart';
import 'package:intl/intl.dart';

class MemberPortalScreen extends StatefulWidget {
  const MemberPortalScreen({super.key});

  @override
  State<MemberPortalScreen> createState() => _MemberPortalScreenState();
}

class _MemberPortalScreenState extends State<MemberPortalScreen> {
  Map<String, dynamic>? _member;
  String? _memberId;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMember();
  }

  Future<void> _loadMember() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      context.go('/auth');
      return;
    }

    // Normalize phone: strip all non-digits
    final rawPhone = user.phoneNumber ?? '';
    final digitsOnly = rawPhone.replaceAll(RegExp(r'[^\d]'), '');
    // Try all possible stored formats
    final phonesToTry = {
      rawPhone,                          // +919876543210
      digitsOnly,                        // 919876543210
      digitsOnly.length > 10 ? digitsOnly.substring(digitsOnly.length - 10) : digitsOnly, // 9876543210
      '0${digitsOnly.length > 10 ? digitsOnly.substring(digitsOnly.length - 10) : digitsOnly}', // 09876543210
    }.toList();

    // Fetch all members and match by normalized phone
    final allSnap = await FirebaseFirestore.instance
        .collection('members')
        .get();

    QueryDocumentSnapshot? match;
    for (final doc in allSnap.docs) {
      final storedPhone = (doc.data() as Map)['phone']?.toString() ?? '';
      final storedDigits = storedPhone.replaceAll(RegExp(r'[^\d]'), '');
      final storedLast10 = storedDigits.length >= 10
          ? storedDigits.substring(storedDigits.length - 10)
          : storedDigits;
      final authLast10 = digitsOnly.length >= 10
          ? digitsOnly.substring(digitsOnly.length - 10)
          : digitsOnly;
      if (storedLast10 == authLast10 && authLast10.isNotEmpty) {
        match = doc;
        break;
      }
    }

    if (match == null) {
      setState(() {
        _error = 'Phone not registered (${rawPhone}).\nAsk your coach to add your number to the club.';
        _loading = false;
      });
      return;
    }

    setState(() {
      _memberId = match!.id;
      _member = match.data() as Map<String, dynamic>;
      _loading = false;
    });
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) context.go('/auth');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Member Portal'),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.error.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person_off,
                      size: 56, color: AppColors.error),
                ),
                const SizedBox(height: 20),
                const Text('Not Registered',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 12),
                Text(_error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                        height: 1.6)),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _signOut,
                    icon: const Icon(Icons.logout),
                    label: const Text('Sign Out & Try Again'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final name = _member?['name'] ?? 'Member';
    final currentWeight =
        (_member?['currentWeight'] ?? 0).toDouble();
    final startWeight =
        (_member?['startWeight'] ?? 0).toDouble();
    final targetWeight =
        (_member?['targetWeight'] ?? 0).toDouble();
    final streak = (_member?['currentStreak'] ?? 0) as int;
    final totalAttendance =
        (_member?['totalAttendance'] ?? 0) as int;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: _loadMember,
        child: CustomScrollView(
          slivers: [
            // Header
            SliverAppBar(
              expandedHeight: 180,
              pinned: true,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  icon: const Icon(Icons.logout),
                  onPressed: _signOut,
                  tooltip: 'Sign Out',
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration:
                      const BoxDecoration(gradient: AppColors.heroGradient),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 48),
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: Colors.white.withOpacity(0.3),
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : 'M',
                          style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: Colors.white),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold)),
                      const Text('AAVEG Member',
                          style: TextStyle(
                              color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Today's action
                  _LogTodayCard(memberId: _memberId!, memberName: name),
                  const SizedBox(height: 16),

                  // Personal Health Assistant
                  _DailyLogBanner(memberId: _memberId!, memberName: name),
                  const SizedBox(height: 16),

                  // Weight progress
                  if (startWeight > 0)
                    _WeightProgressCard(
                      start: startWeight,
                      current: currentWeight,
                      target: targetWeight,
                    ),
                  if (startWeight > 0) const SizedBox(height: 16),

                  // Stats
                  Row(
                    children: [
                      _StatCard(
                        label: 'Streak',
                        value: '$streak',
                        unit: 'days',
                        icon: Icons.local_fire_department,
                        color: AppColors.accent,
                      ),
                      const SizedBox(width: 12),
                      _StatCard(
                        label: 'Sessions',
                        value: '$totalAttendance',
                        unit: 'total',
                        icon: Icons.check_circle,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 12),
                      _StatCard(
                        label: 'Lost',
                        value: startWeight > 0 && currentWeight > 0
                            ? (startWeight - currentWeight)
                                .toStringAsFixed(1)
                            : '—',
                        unit: 'kg',
                        icon: Icons.trending_down,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Weight history
                  _WeightHistoryCard(memberId: _memberId!),
                  const SizedBox(height: 16),

                  // Body Parameters
                  _BodyParamsCard(memberId: _memberId!),
                  const SizedBox(height: 16),

                  // Attendance
                  _AttendanceCard(memberId: _memberId!),
                  const SizedBox(height: 16),

                  // Membership
                  _MembershipCard(memberId: _memberId!),
                  const SizedBox(height: 16),

                  // Motivation
                  _MotivationCard(streak: streak),
                  const SizedBox(height: 80),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Log Today Card ─────────────────────────────────────────────────────────────
class _LogTodayCard extends StatefulWidget {
  final String memberId;
  final String memberName;
  const _LogTodayCard(
      {required this.memberId, required this.memberName});

  @override
  State<_LogTodayCard> createState() => _LogTodayCardState();
}

class _LogTodayCardState extends State<_LogTodayCard> {
  bool _loggedToday = false;
  final _weightCtrl = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _checkLoggedToday();
  }

  Future<void> _checkLoggedToday() async {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final snap = await FirebaseFirestore.instance
        .collection('weight_logs')
        .where('memberId', isEqualTo: widget.memberId)
        .get();

    final todayLog = snap.docs.any((d) {
      final loggedAt = (d['loggedAt'] as Timestamp).toDate();
      return loggedAt.isAfter(start);
    });

    setState(() => _loggedToday = todayLog);
  }

  Future<void> _saveWeight() async {
    final w = double.tryParse(_weightCtrl.text);
    if (w == null || w < 20 || w > 300) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a valid weight (20–300 kg)')));
      return;
    }
    setState(() => _saving = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
      await FirebaseFirestore.instance.collection('weight_logs').add({
        'memberId': widget.memberId,
        'loggedBy': uid,
        'weight': w,
        'loggedAt': Timestamp.now(),
        'note': '',
      });
      await FirebaseFirestore.instance
          .collection('members')
          .doc(widget.memberId)
          .update({
        'currentWeight': w,
        'lastLogDate': Timestamp.now(),
      });
      setState(() {
        _loggedToday = true;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Weight logged! Great work 💪'),
            backgroundColor: AppColors.success),
      );
    } catch (e) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loggedToday) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.success.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.success.withOpacity(0.3)),
        ),
        child: const Row(
          children: [
            Icon(Icons.check_circle, color: AppColors.success, size: 28),
            SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Today's weight logged ✓",
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.success,
                        fontSize: 15)),
                Text('Pull down to refresh',
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 12)),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.monitor_weight, color: Colors.white, size: 22),
              SizedBox(width: 8),
              Text("Log Today's Weight",
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16)),
            ],
          ),
          const SizedBox(height: 4),
          const Text('Daily tracking = faster results',
              style:
                  TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _weightCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true),
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20),
                  decoration: InputDecoration(
                    hintText: '70.5',
                    hintStyle: TextStyle(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: 20),
                    suffixText: 'kg',
                    suffixStyle: const TextStyle(
                        color: Colors.white70, fontSize: 16),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                          color: Colors.white.withOpacity(0.4)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          const BorderSide(color: Colors.white, width: 2),
                    ),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.15),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: _saving ? null : _saveWeight,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 18),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary))
                    : const Text('Save',
                        style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Weight Progress Card ───────────────────────────────────────────────────────
class _WeightProgressCard extends StatelessWidget {
  final double start;
  final double current;
  final double target;
  const _WeightProgressCard(
      {required this.start,
      required this.current,
      required this.target});

  @override
  Widget build(BuildContext context) {
    final totalToLose = start - target;
    final lost = start - current;
    final progress = totalToLose > 0
        ? (lost / totalToLose).clamp(0.0, 1.0)
        : 0.0;
    final pct = (progress * 100).toInt();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Weight Goal',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15)),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('$pct% done',
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 12,
              backgroundColor: AppColors.primaryLight.withOpacity(0.2),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _weightPill('Start', start, AppColors.textSecondary),
              _weightPill('Current', current, AppColors.primary),
              _weightPill('Target', target, AppColors.success),
            ],
          ),
          if (lost > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.success.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.trending_down,
                      color: AppColors.success, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    'You\'ve lost ${lost.toStringAsFixed(1)} kg! ${totalToLose > 0 ? '${(totalToLose - lost).toStringAsFixed(1)} kg to go.' : ''}',
                    style: const TextStyle(
                        color: AppColors.success,
                        fontWeight: FontWeight.w600,
                        fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _weightPill(String label, double val, Color color) {
    return Column(
      children: [
        Text('${val.toStringAsFixed(1)} kg',
            style: TextStyle(
                fontWeight: FontWeight.bold, color: color, fontSize: 15)),
        Text(label,
            style: const TextStyle(
                fontSize: 11, color: AppColors.textSecondary)),
      ],
    );
  }
}

// ── Stat Card ─────────────────────────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final Color color;
  const _StatCard(
      {required this.label,
      required this.value,
      required this.unit,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    color: color)),
            Text(unit,
                style: const TextStyle(
                    fontSize: 10, color: AppColors.textSecondary)),
            Text(label,
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

// ── Weight History Card ────────────────────────────────────────────────────────
class _WeightHistoryCard extends StatelessWidget {
  final String memberId;
  const _WeightHistoryCard({required this.memberId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('weight_logs')
          .where('memberId', isEqualTo: memberId)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        docs.sort((a, b) {
          final at = (a['loggedAt'] as Timestamp).toDate();
          final bt = (b['loggedAt'] as Timestamp).toDate();
          return bt.compareTo(at);
        });
        final recent = docs.take(7).toList();

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Weight History (last 7 days)',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 12),
              if (recent.isEmpty)
                const Text('No logs yet. Start logging today!',
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 13))
              else
                ...recent.map((d) {
                  final data = d.data() as Map<String, dynamic>;
                  final date =
                      (data['loggedAt'] as Timestamp).toDate();
                  final w = (data['weight'] as num).toDouble();
                  return Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          DateFormat('EEE, dd MMM').format(date),
                          style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13),
                        ),
                        Text(
                          '${w.toStringAsFixed(1)} kg',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: AppColors.textPrimary),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}

// ── Body Params Card ──────────────────────────────────────────────────────────
class _BodyParamsCard extends StatelessWidget {
  final String memberId;
  const _BodyParamsCard({required this.memberId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('body_params')
          .where('memberId', isEqualTo: memberId)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        docs.sort((a, b) {
          final at = (a['recordedAt'] as Timestamp).toDate();
          final bt = (b['recordedAt'] as Timestamp).toDate();
          return bt.compareTo(at);
        });
        final latest = docs.isNotEmpty ? docs.first.data() as Map<String, dynamic> : null;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Latest Body Stats',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 12),
              if (latest == null)
                const Text('No body measurements yet.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13))
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (latest['bmi'] != null)
                      _statChip('BMI', '${(latest['bmi'] as num).toStringAsFixed(1)}', AppColors.primary),
                    if (latest['bodyFatPercent'] != null)
                      _statChip('Body Fat', '${(latest['bodyFatPercent'] as num).toStringAsFixed(1)}%', AppColors.accent),
                    if (latest['muscleMassKg'] != null)
                      _statChip('Muscle', '${(latest['muscleMassKg'] as num).toStringAsFixed(1)} kg', AppColors.success),
                    if (latest['bmr'] != null)
                      _statChip('BMR', '${(latest['bmr'] as num).toInt()} kcal', AppColors.info),
                    if (latest['visceralFat'] != null)
                      _statChip('Visceral', '${(latest['visceralFat'] as num).toInt()}', AppColors.warning),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _statChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 14)),
          Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

// ── Attendance Card ────────────────────────────────────────────────────────────
class _AttendanceCard extends StatelessWidget {
  final String memberId;
  const _AttendanceCard({required this.memberId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('attendance')
          .where('memberId', isEqualTo: memberId)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        docs.sort((a, b) {
          final at = (a['date'] as Timestamp).toDate();
          final bt = (b['date'] as Timestamp).toDate();
          return bt.compareTo(at);
        });
        final present = docs.where((d) => (d['status'] ?? '') == 'present').length;
        final recent = docs.take(5).toList();

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Attendance', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.success.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('$present / ${docs.length} Present',
                        style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w600, fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (recent.isEmpty)
                const Text('No attendance records yet.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13))
              else
                ...recent.map((d) {
                  final data = d.data() as Map<String, dynamic>;
                  final date = (data['date'] as Timestamp).toDate();
                  final status = data['status'] ?? 'absent';
                  final isPresent = status == 'present';
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(DateFormat('EEE, dd MMM').format(date),
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: (isPresent ? AppColors.success : AppColors.error).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            isPresent ? 'Present' : 'Absent',
                            style: TextStyle(
                                color: isPresent ? AppColors.success : AppColors.error,
                                fontWeight: FontWeight.w600,
                                fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}

// ── Membership Card ────────────────────────────────────────────────────────────
class _MembershipCard extends StatelessWidget {
  final String memberId;
  const _MembershipCard({required this.memberId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('memberships')
          .where('memberId', isEqualTo: memberId)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: const Row(
              children: [
                Icon(Icons.card_membership, color: AppColors.textSecondary),
                SizedBox(width: 10),
                Text('No membership plan active.', style: TextStyle(color: AppColors.textSecondary)),
              ],
            ),
          );
        }
        final m = docs.first.data() as Map<String, dynamic>;
        final end = (m['endDate'] as Timestamp).toDate();
        final daysLeft = end.difference(DateTime.now()).inDays.clamp(0, 30);
        final present = (m['presentDays'] ?? 0) as int;
        final total = (m['totalDays'] ?? 30) as int;
        final progress = (present / total).clamp(0.0, 1.0);

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Membership', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                  Text('$daysLeft days left', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: Colors.white.withOpacity(0.3),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              const SizedBox(height: 8),
              Text('$present / $total sessions attended',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
        );
      },
    );
  }
}

// ── Daily Log Banner ──────────────────────────────────────────────────────────
class _DailyLogBanner extends StatelessWidget {
  final String memberId;
  final String memberName;
  const _DailyLogBanner({required this.memberId, required this.memberName});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/daily-log/$memberId/${Uri.encodeComponent(memberName)}'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0B1D13), Color(0xFF1B3A26)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.gold.withOpacity(0.4)),
          boxShadow: [
            BoxShadow(
              color: AppColors.gold.withOpacity(0.12),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.gold.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.gold.withOpacity(0.4)),
              ),
              child: const Icon(Icons.restaurant_menu, color: AppColors.gold, size: 26),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Personal Health Assistant',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15)),
                  SizedBox(height: 3),
                  Text('Track food, exercise & get AI coach insights',
                      style: TextStyle(color: Colors.white60, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.gold),
          ],
        ),
      ),
    );
  }
}

// ── Motivation Card ────────────────────────────────────────────────────────────
class _MotivationCard extends StatelessWidget {
  final int streak;
  const _MotivationCard({required this.streak});

  @override
  Widget build(BuildContext context) {
    String msg;
    if (streak == 0) {
      msg = 'Start your streak today! Every expert was once a beginner. 🌱';
    } else if (streak < 5) {
      msg = 'Great start! $streak days in — keep the momentum going! 💚';
    } else if (streak < 15) {
      msg =
          '$streak day streak! You\'re building a real habit. Your coach is proud! 🔥';
    } else {
      msg =
          '$streak days strong! You are unstoppable. This is what AAVEG momentum looks like! ⚡';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Text('💪', style: TextStyle(fontSize: 32)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              msg,
              style: const TextStyle(
                  color: Colors.white, fontSize: 13, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
