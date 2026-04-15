import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:aaveg/core/constants/app_colors.dart';
import 'package:aaveg/core/models/member_model.dart';
import 'package:aaveg/core/providers/members_provider.dart';

enum MemberFilter { all, active, inactive, notLoggedToday }

class MembersListScreen extends ConsumerStatefulWidget {
  const MembersListScreen({super.key});

  @override
  ConsumerState<MembersListScreen> createState() => _MembersListScreenState();
}

class _MembersListScreenState extends ConsumerState<MembersListScreen> {
  final _searchController = TextEditingController();
  MemberFilter _filter = MemberFilter.all;
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Member> _applyFilters(List<Member> members) {
    var filtered = members.where((m) {
      if (_searchQuery.isEmpty) return true;
      return m.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          m.phone.contains(_searchQuery);
    }).toList();

    switch (_filter) {
      case MemberFilter.all:
        break;
      case MemberFilter.active:
        filtered =
            filtered.where((m) => m.status == MemberStatus.active).toList();
        break;
      case MemberFilter.inactive:
        filtered =
            filtered.where((m) => m.status == MemberStatus.inactive).toList();
        break;
      case MemberFilter.notLoggedToday:
        filtered = filtered.where((m) => !m.hasLoggedToday).toList();
        break;
    }
    return filtered;
  }

  Color _goalColor(Member m) {
    switch (m.weightGoal) {
      case WeightGoal.loss:
        return AppColors.weightLoss;
      case WeightGoal.gain:
        return AppColors.weightGain;
      case WeightGoal.maintenance:
        return AppColors.weightStable;
    }
  }

  String _goalLabel(Member m) {
    switch (m.weightGoal) {
      case WeightGoal.loss:
        return 'Loss';
      case WeightGoal.gain:
        return 'Gain';
      case WeightGoal.maintenance:
        return 'Maintain';
    }
  }

  @override
  Widget build(BuildContext context) {
    final membersAsync = ref.watch(coachMembersProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Members'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_alt_1),
            tooltip: 'Add Member',
            onPressed: () => context.push('/add-member'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/add-member'),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.person_add, color: Colors.white),
        label: const Text('Add Member',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Search members...',
                prefixIcon: const Icon(Icons.search, color: AppColors.textHint),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),

          // Filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: MemberFilter.values.map((f) {
                final labels = {
                  MemberFilter.all: 'All',
                  MemberFilter.active: 'Active',
                  MemberFilter.inactive: 'Inactive',
                  MemberFilter.notLoggedToday: 'Not Logged Today',
                };
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(labels[f]!),
                    selected: _filter == f,
                    onSelected: (_) => setState(() => _filter = f),
                    selectedColor: AppColors.primary.withOpacity(0.15),
                    checkmarkColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: _filter == f
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      fontWeight: _filter == f
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 8),

          // Members list
          Expanded(
            child: membersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Text('Error: $e',
                    style: const TextStyle(color: AppColors.error)),
              ),
              data: (members) {
                final filtered = _applyFilters(members);
                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.group_off,
                            size: 64,
                            color: AppColors.textHint.withOpacity(0.5)),
                        const SizedBox(height: 16),
                        const Text(
                          'No members found',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 16,
                          ),
                        ),
                        if (_filter == MemberFilter.all &&
                            _searchQuery.isEmpty) ...[
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: () => context.push('/add-member'),
                            icon: const Icon(Icons.person_add),
                            label: const Text('Add your first member'),
                          ),
                        ],
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final member = filtered[index];
                    return _MemberTile(
                      member: member,
                      goalColor: _goalColor(member),
                      goalLabel: _goalLabel(member),
                      onTap: () => context.push('/member/${member.id}'),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  final Member member;
  final Color goalColor;
  final String goalLabel;
  final VoidCallback onTap;

  const _MemberTile({
    required this.member,
    required this.goalColor,
    required this.goalLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Avatar
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.primary.withOpacity(0.15),
                backgroundImage: member.photoUrl != null
                    ? NetworkImage(member.photoUrl!)
                    : null,
                child: member.photoUrl == null
                    ? Text(
                        member.name.isNotEmpty
                            ? member.name[0].toUpperCase()
                            : '?',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            member.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: AppColors.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Attended today dot
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: member.hasLoggedToday
                                ? AppColors.present
                                : AppColors.absent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          '${member.currentWeight} kg',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: goalColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            goalLabel,
                            style: TextStyle(
                              color: goalColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Icon(Icons.local_fire_department,
                            size: 14, color: AppColors.accent),
                        const SizedBox(width: 2),
                        Text(
                          '${member.currentStreak}d',
                          style: const TextStyle(
                            color: AppColors.accent,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // Progress bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: member.progressPercent / 100,
                        backgroundColor: AppColors.cardBorder,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(goalColor),
                        minHeight: 5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${member.progressPercent.toStringAsFixed(0)}% to goal',
                      style: const TextStyle(
                        color: AppColors.textHint,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right,
                  color: AppColors.textHint, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
