import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:aaveg/core/constants/app_colors.dart';
import 'package:aaveg/core/constants/app_strings.dart';
import 'package:aaveg/core/models/coach_model.dart';
import 'package:aaveg/core/providers/coach_provider.dart';
import 'package:aaveg/core/providers/members_provider.dart';

class BusinessDashboardScreen extends ConsumerWidget {
  const BusinessDashboardScreen({super.key});

  String _rankLabel(CoachRank rank) {
    switch (rank) {
      case CoachRank.member:
        return 'Member';
      case CoachRank.supervisor:
        return 'Supervisor';
      case CoachRank.worldTeam:
        return 'World Team';
      case CoachRank.globalExpansionTeam:
        return 'Global Expansion Team';
      case CoachRank.millionDollarTeam:
        return 'Million Dollar Team';
      case CoachRank.president:
        return 'President\'s Team';
    }
  }

  String _nextRankLabel(CoachRank rank) {
    switch (rank) {
      case CoachRank.member:
        return 'Supervisor';
      case CoachRank.supervisor:
        return 'World Team';
      case CoachRank.worldTeam:
        return 'Global Expansion Team';
      case CoachRank.globalExpansionTeam:
        return 'Million Dollar Team';
      case CoachRank.millionDollarTeam:
        return 'President\'s Team';
      case CoachRank.president:
        return 'Achieved Top Rank!';
    }
  }

  double _rankProgress(double volumePoints, CoachRank rank) {
    // Simplified thresholds
    switch (rank) {
      case CoachRank.member:
        return (volumePoints / 2500).clamp(0.0, 1.0);
      case CoachRank.supervisor:
        return (volumePoints / 4000).clamp(0.0, 1.0);
      case CoachRank.worldTeam:
        return (volumePoints / 10000).clamp(0.0, 1.0);
      case CoachRank.globalExpansionTeam:
        return (volumePoints / 25000).clamp(0.0, 1.0);
      default:
        return 1.0;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coachAsync = ref.watch(coachProvider);
    final membersAsync = ref.watch(coachMembersProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(AppStrings.business),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.push('/profile'),
          ),
        ],
      ),
      body: coachAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
            child: Text('Error: $e',
                style: const TextStyle(color: AppColors.error))),
        data: (coach) {
          if (coach == null) {
            return const Center(child: Text('Coach profile not found'));
          }

          final members = membersAsync.valueOrNull ?? [];
          final activeCount =
              members.where((m) => m.status.name == 'active').length;
          final totalKgLost = members.fold<double>(
            0,
            (sum, m) => sum + (m.startWeight - m.currentWeight).clamp(0, 999),
          );
          final goalsAchieved =
              members.where((m) => m.progressPercent >= 100).length;
          final longestStreak = members.isEmpty
              ? 0
              : members.map((m) => m.currentStreak).reduce((a, b) => a > b ? a : b);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Rank Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.emoji_events,
                            color: Colors.amber, size: 28),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Current Rank',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              _rankLabel(coach.rank),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Progress to ${_nextRankLabel(coach.rank)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: _rankProgress(coach.volumePoints, coach.rank),
                        backgroundColor: Colors.white24,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            Colors.amber),
                        minHeight: 10,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${coach.volumePoints.toStringAsFixed(0)} VP this month',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Stats row
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: Icons.group,
                      label: 'Active Members',
                      value: '$activeCount',
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.trending_up,
                      label: 'Volume Points',
                      value:
                          coach.volumePoints.toStringAsFixed(0),
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // FSSAI Card
              _FssaiCard(coach: coach),
              const SizedBox(height: 16),

              // Certifications
              const Text(
                'Certifications',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  children: [
                    _CertRow(
                      label: 'Yoga Instructor',
                      icon: Icons.self_improvement,
                      active: coach.isYogaInstructor,
                    ),
                    const Divider(color: AppColors.divider),
                    _CertRow(
                      label: 'Nutrition Coach',
                      icon: Icons.health_and_safety,
                      active: coach.isNutritionCoach,
                    ),
                    if (coach.certifications.isNotEmpty) ...[
                      const Divider(color: AppColors.divider),
                      ...coach.certifications.map(
                        (c) => _CertRow(
                          label: c,
                          icon: Icons.verified,
                          active: true,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Coach Matters — Impact section
              const Text(
                'Coach Matters',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: AppColors.primary.withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    // Motivational banner
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 16),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'You\'ve changed ${members.length} lives this month!',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _ImpactStat(
                            icon: Icons.monitor_weight,
                            label: 'Total Lost',
                            value:
                                '${totalKgLost.toStringAsFixed(1)} kg',
                            color: AppColors.weightLoss,
                          ),
                        ),
                        Expanded(
                          child: _ImpactStat(
                            icon: Icons.flag,
                            label: 'Goals Hit',
                            value: '$goalsAchieved',
                            color: AppColors.accent,
                          ),
                        ),
                        Expanded(
                          child: _ImpactStat(
                            icon: Icons.local_fire_department,
                            label: 'Best Streak',
                            value: '${longestStreak}d',
                            color: AppColors.warning,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // India Herbalife Tips
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.tips_and_updates,
                            color: AppColors.accent),
                        SizedBox(width: 8),
                        Text(
                          'India Business Tips',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ..._businessTips.map((tip) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.circle,
                                  size: 6, color: AppColors.accent),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  tip,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )),
                  ],
                ),
              ),
              const SizedBox(height: 32),
            ],
          );
        },
      ),
    );
  }
}

const _businessTips = [
  'Update your FSSAI before it expires to keep your club running legally.',
  'Share member transformation stories (with permission) on your WhatsApp Business for organic growth.',
  'Collect UPI payments for club memberships — keeps records clean for tax.',
  'Host monthly wellness sessions to retain existing members and attract new ones.',
  'Register your club on Google Maps to improve local visibility.',
  'Maintain a digital attendance log — it strengthens trust with members and Herbalife.',
];

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _FssaiCard extends StatelessWidget {
  final Coach coach;

  const _FssaiCard({required this.coach});

  @override
  Widget build(BuildContext context) {
    final hasLicense = coach.hasFoodLicense;
    final expiry = coach.fssaiExpiryDate;
    final expiringSoon = coach.fssaiExpiringSoon;

    Color statusColor = AppColors.success;
    String statusLabel = 'Valid';
    IconData statusIcon = Icons.check_circle;

    if (!hasLicense) {
      statusColor = AppColors.textHint;
      statusLabel = 'Not Added';
      statusIcon = Icons.info_outline;
    } else if (expiry != null) {
      final daysLeft = expiry.difference(DateTime.now()).inDays;
      if (daysLeft < 0) {
        statusColor = AppColors.error;
        statusLabel = 'Expired';
        statusIcon = Icons.cancel;
      } else if (expiringSoon) {
        statusColor = AppColors.warning;
        statusLabel = 'Expiring Soon';
        statusIcon = Icons.warning_amber;
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.assignment, color: AppColors.primary),
              const SizedBox(width: 8),
              const Text(
                'FSSAI Food License',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(statusIcon, color: statusColor, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      statusLabel,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (hasLicense) ...[
            const SizedBox(height: 10),
            if (coach.fssaiLicenseNumber != null)
              Text(
                'License No: ${coach.fssaiLicenseNumber}',
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 13),
              ),
            if (expiry != null)
              Text(
                'Expires: ${expiry.day}/${expiry.month}/${expiry.year}',
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 13),
              ),
            if (expiringSoon) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Renew License'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.warning,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ],
          if (!hasLicense) ...[
            const SizedBox(height: 8),
            const Text(
              'Add your FSSAI license to run your shake club legally in India.',
              style:
                  TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: () => context.push('/profile'),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add License in Profile'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CertRow extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;

  const _CertRow({
    required this.label,
    required this.icon,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(
            icon,
            color: active ? AppColors.primary : AppColors.textHint,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: active ? AppColors.textPrimary : AppColors.textHint,
                fontWeight:
                    active ? FontWeight.w500 : FontWeight.normal,
              ),
            ),
          ),
          Icon(
            active ? Icons.verified : Icons.circle_outlined,
            color: active ? AppColors.success : AppColors.textHint,
            size: 18,
          ),
        ],
      ),
    );
  }
}

class _ImpactStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _ImpactStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
