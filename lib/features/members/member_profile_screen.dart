import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/member_model.dart';
import '../../core/services/member_service.dart';
import '../../core/providers/members_provider.dart';

class MemberProfileScreen extends ConsumerStatefulWidget {
  final String memberId;
  const MemberProfileScreen({super.key, required this.memberId});

  @override
  ConsumerState<MemberProfileScreen> createState() =>
      _MemberProfileScreenState();
}

class _MemberProfileScreenState extends ConsumerState<MemberProfileScreen> {
  Member? _member;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final m = await ref.read(memberServiceProvider).getMember(widget.memberId);
    if (mounted) setState(() { _member = m; _loading = false; });
  }

  Future<void> _editMember(BuildContext context) async {
    final m = _member!;
    final nameCtrl = TextEditingController(text: m.name);
    final phoneCtrl = TextEditingController(text: m.phone);
    final startCtrl = TextEditingController(text: m.startWeight > 0 ? m.startWeight.toString() : '');
    final currentCtrl = TextEditingController(text: m.currentWeight > 0 ? m.currentWeight.toString() : '');
    final targetCtrl = TextEditingController(text: m.targetWeight > 0 ? m.targetWeight.toString() : '');

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Edit Member', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 16),
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person_outline))),
            const SizedBox(height: 12),
            TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone Number', prefixIcon: Icon(Icons.phone_outlined))),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: startCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Start Weight', suffixText: 'kg'))),
              const SizedBox(width: 10),
              Expanded(child: TextField(controller: currentCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Current Weight', suffixText: 'kg'))),
              const SizedBox(width: 10),
              Expanded(child: TextField(controller: targetCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Target Weight', suffixText: 'kg'))),
            ]),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  await FirebaseFirestore.instance.collection('members').doc(widget.memberId).update({
                    'name': nameCtrl.text.trim(),
                    'phone': phoneCtrl.text.trim(),
                    if (startCtrl.text.isNotEmpty) 'startWeight': double.tryParse(startCtrl.text) ?? m.startWeight,
                    if (currentCtrl.text.isNotEmpty) 'currentWeight': double.tryParse(currentCtrl.text) ?? m.currentWeight,
                    if (targetCtrl.text.isNotEmpty) 'targetWeight': double.tryParse(targetCtrl.text) ?? m.targetWeight,
                  });
                  Navigator.pop(context, true);
                },
                child: const Text('Save Changes'),
              ),
            ),
          ],
        ),
      ),
    );

    if (saved == true) _load();
  }

  Future<void> _deleteMember(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Member?'),
        content: Text('This will permanently delete ${_member!.name} and ALL their data (weight logs, attendance, body params, membership, photos).'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    final db = FirebaseFirestore.instance;
    final id = widget.memberId;
    // Delete all related data
    for (final col in ['weight_logs', 'attendance', 'body_params', 'memberships', 'measurements', 'progress_photos']) {
      final snap = await db.collection(col).where('memberId', isEqualTo: id).get();
      for (final doc in snap.docs) { await doc.reference.delete(); }
    }
    await db.collection('members').doc(id).delete();

    if (mounted) {
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${_member!.name} deleted'), backgroundColor: AppColors.error));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_member == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Member'), backgroundColor: AppColors.primary, foregroundColor: Colors.white),
        body: const Center(child: Text('Member not found')),
      );
    }
    final m = _member!;
    final enc = Uri.encodeComponent(m.name);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          _buildHero(context, m),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Weight progress
                _WeightProgressCard(member: m),
                const SizedBox(height: 14),

                // Quick stat chips
                _QuickStatsRow(member: m),
                const SizedBox(height: 14),

                // Action grid
                _ActionsGrid(memberId: widget.memberId, memberName: m.name, enc: enc),
                const SizedBox(height: 20),

                // Last body params card
                _LastBodyParamsCard(memberId: widget.memberId),
                const SizedBox(height: 14),

                // Weight logs
                _WeightLogsCard(memberId: widget.memberId, memberName: m.name, enc: enc),
                const SizedBox(height: 14),

                // Attendance summary
                _AttendanceSummaryCard(memberId: widget.memberId),
                const SizedBox(height: 14),

                // Membership status
                _MembershipStatusCard(memberId: widget.memberId, memberName: m.name, enc: enc),
                const SizedBox(height: 80),
              ]),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/log-weight/${widget.memberId}/$enc'),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Log Weight', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
    );
  }

  SliverAppBar _buildHero(BuildContext context, Member m) {
    final initials = m.name.trim().isNotEmpty
        ? m.name.trim().split(' ').map((w) => w.isNotEmpty ? w[0] : '').take(2).join()
        : '?';
    return SliverAppBar(
      expandedHeight: 190,
      pinned: true,
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(gradient: AppColors.heroGradient),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 12),
                CircleAvatar(
                  radius: 34,
                  backgroundColor: Colors.white.withOpacity(0.3),
                  backgroundImage: m.photoUrl != null ? NetworkImage(m.photoUrl!) : null,
                  child: m.photoUrl == null
                      ? Text(initials.toUpperCase(), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white))
                      : null,
                ),
                const SizedBox(height: 8),
                Text(m.name, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                Text(
                  '${m.status == MemberStatus.active ? '🟢 Active' : '⚪ Inactive'}  •  ${m.phone}  •  ${m.gender}',
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        IconButton(icon: const Icon(Icons.chat), onPressed: () => context.push('/whatsapp-reminders'), tooltip: 'WhatsApp'),
        IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _editMember(context), tooltip: 'Edit Member'),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: Colors.white),
          onSelected: (val) { if (val == 'delete') _deleteMember(context); },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'delete', child: Row(children: [
              Icon(Icons.delete_outline, color: AppColors.error, size: 20),
              SizedBox(width: 10),
              Text('Delete Member', style: TextStyle(color: AppColors.error)),
            ])),
          ],
        ),
      ],
    );
  }
}

// ── Weight Progress Card ──────────────────────────────────────────────────────
class _WeightProgressCard extends StatelessWidget {
  final Member member;
  const _WeightProgressCard({required this.member});

  @override
  Widget build(BuildContext context) {
    final lost = member.startWeight - member.currentWeight;
    final total = (member.startWeight - member.targetWeight).abs();
    final progress = total > 0 ? (lost / total).clamp(0.0, 1.0) : 0.0;
    final isLoss = lost >= 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Weight Goal Progress', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 4),
                    RichText(
                      text: TextSpan(
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                        children: [
                          TextSpan(text: isLoss ? 'Lost ' : 'Gained '),
                          TextSpan(
                            text: '${lost.abs().toStringAsFixed(1)} kg',
                            style: TextStyle(
                              color: isLoss ? AppColors.success : AppColors.error,
                              fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          TextSpan(text: total > 0 ? ' of ${total.toStringAsFixed(1)} kg goal' : ''),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              CircularPercentIndicator(
                radius: 42,
                lineWidth: 7,
                percent: progress,
                center: Text('${(progress * 100).toInt()}%',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.primary)),
                progressColor: AppColors.primary,
                backgroundColor: AppColors.primaryLight.withOpacity(0.2),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _wPill('Start', '${member.startWeight.toStringAsFixed(1)} kg', AppColors.textSecondary),
              const Expanded(child: Divider(color: AppColors.cardBorder)),
              _wPill('Now', '${member.currentWeight.toStringAsFixed(1)} kg', AppColors.primary),
              const Expanded(child: Divider(color: AppColors.cardBorder)),
              _wPill('Target', '${member.targetWeight.toStringAsFixed(1)} kg', AppColors.success),
            ],
          ),
        ],
      ),
    );
  }

  Widget _wPill(String label, String val, Color color) => Column(
    children: [
      Text(val, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 14)),
      Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
    ],
  );
}

// ── Quick Stats ───────────────────────────────────────────────────────────────
class _QuickStatsRow extends StatelessWidget {
  final Member member;
  const _QuickStatsRow({required this.member});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _chip(Icons.local_fire_department, '${member.currentStreak}d streak', AppColors.accent),
        const SizedBox(width: 8),
        _chip(Icons.check_circle_outline, '${member.totalAttendance} sessions', AppColors.success),
        const SizedBox(width: 8),
        _chip(Icons.calculate_outlined, 'BMI ${member.bmi.toStringAsFixed(1)}', AppColors.info),
      ],
    );
  }

  Widget _chip(IconData icon, String text, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 14),
            const SizedBox(width: 4),
            Flexible(child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 11), overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }
}

// ── Actions Grid ──────────────────────────────────────────────────────────────
class _ActionsGrid extends StatelessWidget {
  final String memberId;
  final String memberName;
  final String enc;
  const _ActionsGrid({required this.memberId, required this.memberName, required this.enc});

  @override
  Widget build(BuildContext context) {
    final items = [
      _A(Icons.monitor_weight_rounded, 'Body\nParams', const Color(0xFF10B981), () => context.push('/body-params/$memberId/$enc')),
      _A(Icons.photo_camera_rounded, 'Progress\nPhotos', const Color(0xFFE8B84B), () => context.push('/progress-photos/$memberId/$enc')),
      _A(Icons.straighten_rounded, 'Measure\nments', const Color(0xFF3B82F6), () => context.push('/measurements/$memberId/$enc')),
      _A(Icons.card_membership_rounded, '30-Day\nPlan', const Color(0xFFFF6B00), () => context.push('/membership/$memberId/$enc')),
      _A(Icons.restaurant_menu_rounded, 'Nutrition\nPlan', const Color(0xFF8B5CF6), () => context.push('/nutrition/$memberId/$enc')),
    ];
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 5,
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      childAspectRatio: 0.85,
      children: items.map((a) => InkWell(
        onTap: a.onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: a.color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: a.color.withOpacity(0.3)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(a.icon, color: a.color, size: 22),
              const SizedBox(height: 4),
              Text(a.label, textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 9, color: a.color, fontWeight: FontWeight.w700, height: 1.3)),
            ],
          ),
        ),
      )).toList(),
    );
  }
}

class _A {
  final IconData icon; final String label; final Color color; final VoidCallback onTap;
  const _A(this.icon, this.label, this.color, this.onTap);
}

// ── Last Body Params Card ─────────────────────────────────────────────────────
class _LastBodyParamsCard extends StatelessWidget {
  final String memberId;
  const _LastBodyParamsCard({required this.memberId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('body_params')
          .where('memberId', isEqualTo: memberId)
          .limit(5)
          .snapshots(),
      builder: (context, snap) {
        final docs = [...(snap.data?.docs ?? [])];
        if (snap.connectionState == ConnectionState.waiting) {
          return const SizedBox(height: 60, child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
        }
        if (docs.isEmpty) return const SizedBox.shrink();

        docs.sort((a, b) {
          final at = ((a.data() as Map)['recordedAt'] as Timestamp?)?.toDate() ?? DateTime(0);
          final bt = ((b.data() as Map)['recordedAt'] as Timestamp?)?.toDate() ?? DateTime(0);
          return bt.compareTo(at);
        });

        final d = docs.first.data() as Map<String, dynamic>;
        final date = (d['recordedAt'] as Timestamp?)?.toDate();

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0, 2))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [
                    const Icon(Icons.biotech, color: AppColors.primary, size: 18),
                    const SizedBox(width: 8),
                    const Text('Body Composition', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  ]),
                  if (date != null)
                    Text(DateFormat('dd MMM').format(date), style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  if ((d['bmi'] ?? 0) > 0) _bodyChip('BMI', (d['bmi'] as num).toStringAsFixed(1), AppColors.info),
                  if ((d['bodyFatPct'] ?? 0) > 0) _bodyChip('Body Fat', '${(d['bodyFatPct'] as num).toStringAsFixed(1)}%', AppColors.warning),
                  if ((d['muscleMassPct'] ?? 0) > 0) _bodyChip('Muscle', '${(d['muscleMassPct'] as num).toStringAsFixed(1)}%', AppColors.success),
                  if ((d['bmr'] ?? 0) > 0) _bodyChip('BMR', '${(d['bmr'] as num).toInt()} kcal', AppColors.accent),
                ],
              ),
              if ((d['visceralFatPct'] ?? 0) > 0 || (d['subcutaneousFatPct'] ?? 0) > 0) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    if ((d['visceralFatPct'] ?? 0) > 0) _bodyChip('Visceral', '${(d['visceralFatPct'] as num).toStringAsFixed(1)}%', AppColors.error),
                    if ((d['subcutaneousFatPct'] ?? 0) > 0) _bodyChip('Subcut.', '${(d['subcutaneousFatPct'] as num).toStringAsFixed(1)}%', const Color(0xFF8B5CF6)),
                    if ((d['bodyAge'] ?? 0) > 0) _bodyChip('Body Age', '${(d['bodyAge'] as num).toInt()} yrs', AppColors.textSecondary),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () {
                  // Navigate to body params - memberId available via closure in parent
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: const [
                    Text('View history', style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
                    Icon(Icons.chevron_right, color: AppColors.primary, size: 16),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _bodyChip(String label, String value, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13), textAlign: TextAlign.center),
            Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 9), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

// ── Weight Logs Card ──────────────────────────────────────────────────────────
class _WeightLogsCard extends StatelessWidget {
  final String memberId;
  final String memberName;
  final String enc;
  const _WeightLogsCard({required this.memberId, required this.memberName, required this.enc});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('weight_logs')
          .where('memberId', isEqualTo: memberId)
          .limit(7)
          .snapshots(),
      builder: (context, snap) {
        final docs = [...(snap.data?.docs ?? [])];
        docs.sort((a, b) {
          final at = ((a.data() as Map)['loggedAt'] as Timestamp?)?.toDate() ?? DateTime(0);
          final bt = ((b.data() as Map)['loggedAt'] as Timestamp?)?.toDate() ?? DateTime(0);
          return bt.compareTo(at);
        });

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0, 2))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: const [
                    Icon(Icons.monitor_weight, color: AppColors.primary, size: 18),
                    SizedBox(width: 8),
                    Text('Weight Logs', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  ]),
                  TextButton(
                    onPressed: () => context.push('/weight-history/$memberId/$enc'),
                    style: TextButton.styleFrom(minimumSize: Size.zero, padding: EdgeInsets.zero),
                    child: const Row(children: [
                      Text('Chart', style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
                      Icon(Icons.show_chart, color: AppColors.primary, size: 16),
                    ]),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (docs.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: const Center(
                    child: Text('No weight logs yet\nTap "Log Weight" below to start',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.5)),
                  ),
                )
              else
                ...docs.map((doc) {
                  final d = doc.data() as Map<String, dynamic>;
                  final loggedAt = (d['loggedAt'] as Timestamp?)?.toDate();
                  final weight = (d['weight'] as num?)?.toDouble() ?? 0;
                  final bf = d['bodyFatPercent'];
                  final mm = d['muscleMassKg'];
                  final notes = d['notes'] as String?;
                  final coachId = d['coachId'] as String?;
                  final loggedByCoach = d['loggedByCoach'] == true || coachId != null;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: Text(
                              loggedAt != null ? '${loggedAt.day}\n${_mon(loggedAt.month)}' : '--',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text('${weight.toStringAsFixed(1)} kg',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary)),
                                  const SizedBox(width: 8),
                                  if (bf != null)
                                    _microBadge('BF ${(bf as num).toStringAsFixed(1)}%', AppColors.warning),
                                  if (mm != null)
                                    _microBadge('💪 ${(mm as num).toStringAsFixed(1)}kg', AppColors.success),
                                ],
                              ),
                              if (notes != null && notes.isNotEmpty)
                                Text(notes, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                        if (loggedByCoach)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.08), borderRadius: BorderRadius.circular(6)),
                            child: const Text('Coach', style: TextStyle(color: AppColors.primary, fontSize: 9, fontWeight: FontWeight.w600)),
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

  Widget _microBadge(String text, Color color) => Container(
    margin: const EdgeInsets.only(right: 4),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
    child: Text(text, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
  );

  String _mon(int m) => ['', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][m];
}

// ── Attendance Summary Card ───────────────────────────────────────────────────
class _AttendanceSummaryCard extends StatelessWidget {
  final String memberId;
  const _AttendanceSummaryCard({required this.memberId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('attendance')
          .where('memberId', isEqualTo: memberId)
          .limit(10)
          .snapshots(),
      builder: (context, snap) {
        final docs = [...(snap.data?.docs ?? [])];
        if (docs.isEmpty && snap.connectionState != ConnectionState.waiting) return const SizedBox.shrink();

        docs.sort((a, b) {
          final at = ((a.data() as Map)['markedAt'] as Timestamp?)?.toDate() ??
              ((a.data() as Map)['date'] as Timestamp?)?.toDate() ?? DateTime(0);
          final bt = ((b.data() as Map)['markedAt'] as Timestamp?)?.toDate() ??
              ((b.data() as Map)['date'] as Timestamp?)?.toDate() ?? DateTime(0);
          return bt.compareTo(at);
        });

        final present = docs.where((d) => (d.data() as Map)['status'] == 'present').length;
        final absent = docs.where((d) => (d.data() as Map)['status'] == 'absent').length;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0, 2))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: const [
                Icon(Icons.how_to_reg, color: AppColors.primary, size: 18),
                SizedBox(width: 8),
                Text('Attendance (Recent)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              ]),
              const SizedBox(height: 12),
              Row(
                children: [
                  _attStat('Present', present, AppColors.success),
                  const SizedBox(width: 8),
                  _attStat('Absent', absent, AppColors.error),
                  const SizedBox(width: 8),
                  _attStat('Total', docs.length, AppColors.info),
                ],
              ),
              const SizedBox(height: 12),
              ...docs.take(5).map((doc) {
                final d = doc.data() as Map<String, dynamic>;
                final date = (d['date'] as Timestamp?)?.toDate();
                final status = d['status'] as String? ?? 'absent';
                final isPresent = status == 'present';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 8, height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isPresent ? AppColors.success : AppColors.error,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          date != null ? DateFormat('EEE, dd MMM yyyy').format(date) : 'Unknown date',
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (isPresent ? AppColors.success : AppColors.error).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isPresent ? 'Present' : 'Absent',
                          style: TextStyle(
                            color: isPresent ? AppColors.success : AppColors.error,
                            fontSize: 11, fontWeight: FontWeight.w600,
                          ),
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

  Widget _attStat(String label, int value, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Text('$value', style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 20)),
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 10)),
        ],
      ),
    ),
  );
}

// ── Membership Status Card ────────────────────────────────────────────────────
class _MembershipStatusCard extends StatelessWidget {
  final String memberId;
  final String memberName;
  final String enc;
  const _MembershipStatusCard({required this.memberId, required this.memberName, required this.enc});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('memberships')
          .where('memberId', isEqualTo: memberId)
          .limit(1)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty && snap.connectionState != ConnectionState.waiting) {
          return InkWell(
            onTap: () => context.push('/membership/$memberId/$enc'),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.accent.withOpacity(0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.accent.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.card_membership, color: AppColors.accent, size: 22),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('No Active Membership', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        Text('Tap to start 30-day plan (₹7500)', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.textHint),
                ],
              ),
            ),
          );
        }

        if (docs.isEmpty) return const SizedBox.shrink();

        final m = docs.first.data() as Map<String, dynamic>;
        final start = (m['startDate'] as Timestamp?)?.toDate();
        final end = (m['endDate'] as Timestamp?)?.toDate();
        final daysLeft = end != null ? end.difference(DateTime.now()).inDays.clamp(0, 30) : 0;
        final present = (m['presentDays'] ?? 0) as int;
        final total = present + (m['leisureDays'] ?? 0) + (m['sampleDays'] ?? 0) + (m['absentDays'] ?? 0);
        final progress = (total / 30).clamp(0.0, 1.0);

        return InkWell(
          onTap: () => context.push('/membership/$memberId/$enc'),
          borderRadius: BorderRadius.circular(14),
          child: Container(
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
                    Row(children: const [
                      Icon(Icons.card_membership, color: Colors.white, size: 18),
                      SizedBox(width: 8),
                      Text('30-Day Membership', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                    ]),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                      child: Text('$daysLeft days left', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Day $total of 30 — $present present', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    if (end != null)
                      Text('Ends ${DateFormat('dd MMM').format(end)}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
