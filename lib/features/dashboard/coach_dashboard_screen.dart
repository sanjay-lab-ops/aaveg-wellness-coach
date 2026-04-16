import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:aaveg/core/constants/app_colors.dart';
import 'package:aaveg/core/constants/app_strings.dart';
import 'package:aaveg/core/models/coach_model.dart';
import 'package:aaveg/core/models/member_model.dart';
import 'package:aaveg/core/models/reminder_model.dart';
import 'package:aaveg/core/providers/coach_provider.dart';
import 'package:aaveg/core/providers/members_provider.dart';

class CoachDashboardScreen extends ConsumerWidget {
  const CoachDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coach = ref.watch(coachProvider).asData?.value;
    final members = ref.watch(coachMembersProvider).asData?.value ?? [];
    final todayAttendance = ref.watch(todayAttendanceProvider).asData?.value ?? [];
    final reminders = ref.watch(coachRemindersProvider).asData?.value ?? [];

    final activeMembers = members.where((m) => m.status == MemberStatus.active).length;
    final pendingMembers = members.where((m) => m.status == MemberStatus.pending).toList();
    final presentToday = todayAttendance.length;
    final loggedToday = members.where((m) => m.hasLoggedToday).length;
    final turnout = activeMembers > 0 ? ((presentToday / activeMembers) * 100).toInt() : 0;

    final name = (coach?.name.isNotEmpty == true) ? coach!.name.split(' ')[0] : 'Coach';
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good Morning' : hour < 17 ? 'Good Afternoon' : 'Good Evening';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // ── Luxury Hero ─────────────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 300,
            floating: false,
            pinned: true,
            backgroundColor: AppColors.darkBg,
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined, color: Colors.white70),
                onPressed: () {},
              ),
              IconButton(
                icon: const Icon(Icons.account_circle_outlined, color: Colors.white70),
                onPressed: () => context.push('/profile'),
              ),
              const SizedBox(width: 4),
            ],
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.parallax,
              background: Container(
                decoration: const BoxDecoration(gradient: AppColors.luxuryGradient),
                child: Stack(
                  children: [
                    // Decorative circles
                    Positioned(
                      right: -40,
                      top: -40,
                      child: Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary.withOpacity(0.08),
                        ),
                      ),
                    ),
                    Positioned(
                      left: -30,
                      bottom: 20,
                      child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.gold.withOpacity(0.05),
                        ),
                      ),
                    ),
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 44),
                            // Greeting
                            Row(
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [AppColors.gold, AppColors.goldDark],
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Center(
                                    child: Text(
                                      name.isNotEmpty ? name[0].toUpperCase() : 'C',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 20,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '$greeting, $name!',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 20,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          Container(
                                            width: 6,
                                            height: 6,
                                            decoration: const BoxDecoration(
                                              color: AppColors.primaryLight,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          const Text(
                                            'AAVEG Wellness Club • Live',
                                            style: TextStyle(
                                              color: Colors.white54,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            // Stats cards
                            Row(
                              children: [
                                _LuxuryStatCard(
                                  value: '$activeMembers',
                                  label: 'Members',
                                  icon: Icons.group_rounded,
                                  color: AppColors.primaryLight,
                                ),
                                const SizedBox(width: 10),
                                _LuxuryStatCard(
                                  value: '$presentToday',
                                  label: 'Present',
                                  icon: Icons.check_circle_rounded,
                                  color: AppColors.success,
                                ),
                                const SizedBox(width: 10),
                                _LuxuryStatCard(
                                  value: '$loggedToday',
                                  label: 'Logged',
                                  icon: Icons.monitor_weight_rounded,
                                  color: AppColors.gold,
                                ),
                                const SizedBox(width: 10),
                                _LuxuryStatCard(
                                  value: '$turnout%',
                                  label: 'Turnout',
                                  icon: Icons.local_fire_department_rounded,
                                  color: AppColors.accent,
                                  highlight: turnout >= 70,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (coach != null && coach.fssaiExpiringSoon) ...[
                  _FssaiAlertBanner(coach: coach),
                  const SizedBox(height: 16),
                ],
                if (reminders.isNotEmpty) ...[
                  _RemindersList(reminders: reminders),
                  const SizedBox(height: 20),
                ],

                // Pending Approvals
                if (pendingMembers.isNotEmpty) ...[
                  _PendingApprovalsCard(members: pendingMembers),
                  const SizedBox(height: 24),
                ],

                // Quick Actions
                _SectionHeader(title: 'Quick Actions', onMore: null),
                const SizedBox(height: 12),
                _QuickActionsGrid(),
                const SizedBox(height: 24),

                // Trust Tools
                _SectionHeader(title: 'Trust & Growth Tools', onMore: null),
                const SizedBox(height: 12),
                _TrustToolsRow(),
                const SizedBox(height: 24),

                // Member Activity
                _SectionHeader(
                  title: 'Member Activity',
                  onMore: () => context.push('/members'),
                ),
                const SizedBox(height: 12),
                _MemberActivityList(members: members),
                const SizedBox(height: 100),
              ]),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/attendance'),
        backgroundColor: AppColors.primary,
        elevation: 4,
        icon: const Icon(Icons.how_to_reg_rounded, color: Colors.white),
        label: const Text(
          'Mark Attendance',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, letterSpacing: 0.3),
        ),
      ),
    );
  }
}

// ── Pending Approvals Card ────────────────────────────────────────────────────
class _PendingApprovalsCard extends StatelessWidget {
  final List<dynamic> members;
  const _PendingApprovalsCard({required this.members});

  Future<void> _approve(BuildContext context, String memberId, String memberName) async {
    await FirebaseFirestore.instance.collection('members').doc(memberId).update({'status': 'active'});
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$memberName approved! They can now access the app.'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<void> _reject(BuildContext context, String memberId, String memberName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reject Member?'),
        content: Text('Remove $memberName from pending list?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await FirebaseFirestore.instance.collection('members').doc(memberId).update({'status': 'inactive'});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.gold.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.gold.withOpacity(0.15), AppColors.gold.withOpacity(0.05)],
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Row(
              children: [
                const Text('🔔', style: TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                const Text('Pending Approvals',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.gold,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('${members.length}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                ),
              ],
            ),
          ),
          ...members.map((m) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.primary.withOpacity(0.15),
                  child: Text(
                    (m.name.isNotEmpty ? m.name[0].toUpperCase() : '?'),
                    style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                      Text(m.phone, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => _reject(context, m.id, m.name),
                  style: TextButton.styleFrom(foregroundColor: AppColors.error, padding: EdgeInsets.zero),
                  child: const Text('Reject', style: TextStyle(fontSize: 12)),
                ),
                const SizedBox(width: 4),
                ElevatedButton(
                  onPressed: () => _approve(context, m.id, m.name),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('Approve', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          )),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

// ── Luxury Stat Card ──────────────────────────────────────────────────────────
class _LuxuryStatCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  final bool highlight;

  const _LuxuryStatCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: highlight ? color.withOpacity(0.15) : Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: highlight ? color.withOpacity(0.5) : Colors.white.withOpacity(0.1),
            width: highlight ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 18,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(color: Colors.white54, fontSize: 9.5, letterSpacing: 0.2),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Section Header ────────────────────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onMore;

  const _SectionHeader({required this.title, this.onMore});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 18,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.gold, AppColors.primary],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
                color: AppColors.textPrimary,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
        if (onMore != null)
          TextButton(
            onPressed: onMore,
            child: const Text(
              'View All',
              style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
      ],
    );
  }
}

// ── Quick Actions Grid ────────────────────────────────────────────────────────
class _QuickActionsGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final actions = [
      _ActionItem(icon: Icons.camera_alt_rounded, label: 'Food\nScanner',
          color: const Color(0xFF10B981), bgColor: const Color(0xFFD1FAE5),
          onTap: () => context.push('/food-scanner')),
      _ActionItem(icon: Icons.chat_rounded, label: 'WhatsApp\nReminders',
          color: const Color(0xFF25D366), bgColor: const Color(0xFFDCFCE7),
          onTap: () => context.push('/whatsapp-reminders')),
      _ActionItem(icon: Icons.how_to_reg_rounded, label: 'Mark\nAttendance',
          color: const Color(0xFF3B82F6), bgColor: const Color(0xFFDBEAFE),
          onTap: () => context.push('/attendance')),
      _ActionItem(icon: Icons.monitor_weight_rounded, label: 'Body\nParams',
          color: const Color(0xFFEF4444), bgColor: const Color(0xFFFEE2E2),
          onTap: () => context.push('/members')),
      _ActionItem(icon: Icons.card_membership_rounded, label: '30-Day\nPlan',
          color: const Color(0xFFFF6B35), bgColor: const Color(0xFFFFEDD5),
          onTap: () => context.push('/members')),
      _ActionItem(icon: Icons.restaurant_menu_rounded, label: 'Nutrition\nPlan',
          color: const Color(0xFF8B5CF6), bgColor: const Color(0xFFEDE9FE),
          onTap: () => context.push('/members')),
      _ActionItem(icon: Icons.straighten_rounded, label: 'Measure\nments',
          color: const Color(0xFF0EA5E9), bgColor: const Color(0xFFE0F2FE),
          onTap: () => context.push('/members')),
      _ActionItem(icon: Icons.bar_chart_rounded, label: 'Business',
          color: const Color(0xFFE8B84B), bgColor: const Color(0xFFFFF8E1),
          onTap: () => context.push('/business')),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.82,
      ),
      itemCount: actions.length,
      itemBuilder: (_, i) => _ActionTile(item: actions[i]),
    );
  }
}

class _ActionItem {
  final IconData icon;
  final String label;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;
  const _ActionItem({required this.icon, required this.label, required this.color, required this.bgColor, required this.onTap});
}

class _ActionTile extends StatelessWidget {
  final _ActionItem item;
  const _ActionTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: item.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: item.bgColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: item.color.withOpacity(0.12),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: item.color.withOpacity(0.18),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(item.icon, color: item.color, size: 22),
            ),
            const SizedBox(height: 7),
            Text(
              item.label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 9.5,
                color: item.color,
                fontWeight: FontWeight.w800,
                height: 1.3,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Trust Tools Row ───────────────────────────────────────────────────────────
class _TrustToolsRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tools = [
      _TrustItem(icon: Icons.badge_rounded, label: 'Coach\nCard',
          color: const Color(0xFF6366F1), onTap: () => context.push('/trust/credibility')),
      _TrustItem(icon: Icons.fact_check_rounded, label: 'Anti-Scam\nKit',
          color: const Color(0xFF10B981), onTap: () => context.push('/trust/anti-scam')),
      _TrustItem(icon: Icons.trending_down_rounded, label: 'Results\nProof',
          color: const Color(0xFFEF4444), onTap: () => context.push('/members')),
      _TrustItem(icon: Icons.self_improvement_rounded, label: 'Lifestyle\nGuide',
          color: const Color(0xFF0EA5E9), onTap: () => context.push('/trust/lifestyle')),
    ];

    return Row(
      children: tools.asMap().entries.map((e) {
        final isLast = e.key == tools.length - 1;
        final t = e.value;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: isLast ? 0 : 10),
            child: GestureDetector(
              onTap: t.onTap,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: t.color.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: t.color.withOpacity(0.2), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: t.color.withOpacity(0.08),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Icon(t.icon, color: t.color, size: 26),
                    const SizedBox(height: 6),
                    Text(
                      t.label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 9.5,
                        color: t.color,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _TrustItem {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _TrustItem({required this.icon, required this.label, required this.color, required this.onTap});
}

// ── FSSAI Alert ───────────────────────────────────────────────────────────────
class _FssaiAlertBanner extends StatelessWidget {
  final Coach coach;
  const _FssaiAlertBanner({required this.coach});

  @override
  Widget build(BuildContext context) {
    final daysLeft = coach.fssaiExpiryDate?.difference(DateTime.now()).inDays ?? 0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warning.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.warning.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('FSSAI License Expiring',
                    style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.warning)),
                Text('Expires in $daysLeft days.',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
          TextButton(
            onPressed: () => context.push('/profile'),
            child: const Text('Renew', style: TextStyle(color: AppColors.warning, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

// ── Reminders ─────────────────────────────────────────────────────────────────
class _RemindersList extends StatelessWidget {
  final List<Reminder> reminders;
  const _RemindersList({required this.reminders});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(width: 8, height: 8,
                decoration: const BoxDecoration(color: AppColors.error, shape: BoxShape.circle)),
            const SizedBox(width: 8),
            const Text('Coach Alerts',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary)),
          ],
        ),
        const SizedBox(height: 10),
        ...reminders.take(3).map((r) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _ReminderTile(reminder: r),
        )),
      ],
    );
  }
}

class _ReminderTile extends StatelessWidget {
  final Reminder reminder;
  const _ReminderTile({required this.reminder});

  IconData get _icon {
    switch (reminder.type) {
      case ReminderType.streakAtRisk: return Icons.local_fire_department;
      case ReminderType.attendance: return Icons.person_off;
      case ReminderType.weightLog: return Icons.monitor_weight_outlined;
      case ReminderType.fssaiExpiry: return Icons.warning_amber;
      default: return Icons.notifications_outlined;
    }
  }

  Color get _color {
    switch (reminder.type) {
      case ReminderType.streakAtRisk: return AppColors.accent;
      case ReminderType.fssaiExpiry: return AppColors.warning;
      default: return AppColors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _color.withOpacity(0.25)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: _color.withOpacity(0.1), shape: BoxShape.circle),
            child: Icon(_icon, color: _color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(reminder.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                Text(reminder.message,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Member Activity ───────────────────────────────────────────────────────────
class _MemberActivityList extends StatelessWidget {
  final List<Member> members;
  const _MemberActivityList({required this.members});

  @override
  Widget build(BuildContext context) {
    if (members.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 36),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]),
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 16)],
              ),
              child: const Icon(Icons.group_add, size: 36, color: Colors.white),
            ),
            const SizedBox(height: 16),
            const Text('No members yet',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary)),
            const SizedBox(height: 4),
            const Text('Add your first member to begin',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => context.push('/add-member'),
              icon: const Icon(Icons.person_add, size: 18),
              label: const Text('Add Member'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: members.take(5).map((m) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _MemberTile(member: m),
      )).toList(),
    );
  }
}

class _MemberTile extends StatelessWidget {
  final Member member;
  const _MemberTile({required this.member});

  @override
  Widget build(BuildContext context) {
    final weightChange = member.currentWeight - member.startWeight;
    final isLoss = weightChange <= 0;

    return GestureDetector(
      onTap: () => context.push('/member/${member.id}'),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2)),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 6)],
              ),
              child: Center(
                child: Text(
                  member.name.isNotEmpty ? member.name[0].toUpperCase() : '?',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(member.name,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        member.hasLoggedToday ? Icons.check_circle_rounded : Icons.cancel_rounded,
                        size: 13,
                        color: member.hasLoggedToday ? AppColors.success : AppColors.error,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        member.hasLoggedToday ? 'Logged today' : 'Not logged',
                        style: TextStyle(
                          fontSize: 11,
                          color: member.hasLoggedToday ? AppColors.success : AppColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Icon(Icons.local_fire_department_rounded, size: 13, color: AppColors.accent),
                      const SizedBox(width: 3),
                      Text('${member.currentStreak}d',
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isLoss
                          ? [AppColors.success.withOpacity(0.15), AppColors.success.withOpacity(0.05)]
                          : [AppColors.error.withOpacity(0.15), AppColors.error.withOpacity(0.05)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: (isLoss ? AppColors.success : AppColors.error).withOpacity(0.3)),
                  ),
                  child: Text(
                    '${isLoss ? '' : '+'}${weightChange.toStringAsFixed(1)} kg',
                    style: TextStyle(
                      color: isLoss ? AppColors.success : AppColors.error,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                const Icon(Icons.chevron_right, size: 16, color: AppColors.textHint),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
