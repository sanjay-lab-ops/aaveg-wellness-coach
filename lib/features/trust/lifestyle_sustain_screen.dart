import 'package:flutter/material.dart';
import 'package:aaveg/core/constants/app_colors.dart';

/// Lifestyle Sustainability Screen
/// Addresses the 3 biggest real complaints about Herbalife in India:
/// 1. "It works for some, not others" → show personalization
/// 2. "Doctors don't recommend it" → show how to work WITH doctors
/// 3. "Once you stop, you gain it all back" → show lifestyle transition plan
class LifestyleSustainScreen extends StatelessWidget {
  const LifestyleSustainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Long-Term Success Plan',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _WhyItWorksSection(),
            const SizedBox(height: 20),
            _DoctorSection(),
            const SizedBox(height: 20),
            _RelapseSection(),
            const SizedBox(height: 20),
            _ExitPlanSection(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

// ── Why It Works For Some, Not Others ────────────────────────────────────────
class _WhyItWorksSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          icon: Icons.people_outline,
          title: 'Why it works for some and not others',
          color: AppColors.primary,
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: const [
              _FactRow(
                icon: Icons.check_circle,
                color: AppColors.success,
                text:
                    'Members who attend 80%+ sessions and log daily: average 8–12 kg lost in 90 days',
              ),
              _FactRow(
                icon: Icons.cancel,
                color: AppColors.error,
                text:
                    'Members who attend irregularly and skip logging: see little or no change',
              ),
              _FactRow(
                icon: Icons.science,
                color: AppColors.info,
                text:
                    'Products are tools. Consistency and coach guidance are the real reason it works.',
              ),
              _FactRow(
                icon: Icons.medical_services,
                color: AppColors.warning,
                text:
                    'Thyroid, PCOS, diabetes can slow results. We track these and adjust the plan.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary.withOpacity(0.3)),
          ),
          child: const Text(
            'This app tracks attendance, weight, mood, and energy daily '
            'so the coach can see exactly WHY a member is or isn\'t progressing '
            'and adjust the plan early — before they give up.',
            style: TextStyle(
                color: AppColors.textPrimary, fontSize: 13, height: 1.6),
          ),
        ),
      ],
    );
  }
}

// ── Doctor's Perspective ──────────────────────────────────────────────────────
class _DoctorSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          icon: Icons.local_hospital_outlined,
          title: 'Doctors don\'t recommend it — here\'s the truth',
          color: AppColors.info,
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              _FactRow(
                icon: Icons.info_outline,
                color: AppColors.info,
                text:
                    'Most doctors don\'t recommend ANY specific brand — not Herbalife, not Nestle, not any supplement. That\'s not the same as saying it\'s harmful.',
              ),
              SizedBox(height: 8),
              _FactRow(
                icon: Icons.info_outline,
                color: AppColors.info,
                text:
                    'Doctors focus on disease treatment, not weight management coaching. They refer to dietitians for that.',
              ),
              SizedBox(height: 8),
              _FactRow(
                icon: Icons.check_circle,
                color: AppColors.success,
                text:
                    'If a member has a medical condition, our coach reviews their doctor\'s advice and works with it, not against it.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Doctor coordination card
        _DoctorCoordCard(),
      ],
    );
  }
}

class _DoctorCoordCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.info.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.info.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('What our coach does for members with conditions:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 10),
          _SmallStep(
              step: '1',
              text: 'Ask about existing health conditions when joining'),
          _SmallStep(
              step: '2',
              text: 'Log health conditions in the member profile'),
          _SmallStep(
              step: '3',
              text: 'Adjust shake plan — e.g., diabetics use less fruit'),
          _SmallStep(
              step: '4',
              text: 'Track energy and mood daily — alert signs of issues'),
          _SmallStep(
              step: '5',
              text:
                  'Tell members: "If your doctor says stop, we stop. Your health first."'),
        ],
      ),
    );
  }
}

class _SmallStep extends StatelessWidget {
  final String step;
  final String text;
  const _SmallStep({required this.step, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: AppColors.info,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(step,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.4)),
          ),
        ],
      ),
    );
  }
}

// ── Relapse / Going Back Section ─────────────────────────────────────────────
class _RelapseSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          icon: Icons.replay,
          title: '"Once you stop, you gain it all back"',
          color: AppColors.warning,
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'This is PARTLY true — and it\'s the most honest thing we can say.',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.textPrimary),
              ),
              SizedBox(height: 10),
              _FactRow(
                icon: Icons.warning_amber,
                color: AppColors.warning,
                text:
                    'If someone loses weight and then goes back to their old diet + no exercise → yes, they will regain weight. That is biology, not Herbalife.',
              ),
              _FactRow(
                icon: Icons.warning_amber,
                color: AppColors.warning,
                text:
                    'This happens with ALL weight loss methods — gym, dieting, medicine — not just Herbalife.',
              ),
              _FactRow(
                icon: Icons.check_circle,
                color: AppColors.success,
                text:
                    'Our job as a coach is to build habits, not dependency on products. The exit plan is part of the coaching.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Exit Plan Section ─────────────────────────────────────────────────────────
class _ExitPlanSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          icon: Icons.flag_outlined,
          title: 'The Exit Plan — built into the coaching',
          color: AppColors.success,
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.success.withOpacity(0.07),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.success.withOpacity(0.3)),
          ),
          child: Column(
            children: const [
              _PhaseRow(
                phase: 'Phase 1\n0–60 days',
                color: AppColors.primary,
                title: 'Product-supported weight loss',
                detail:
                    'Shakes replace 1–2 meals. Coach tracks weight, attendance, and energy daily.',
              ),
              _PhaseRow(
                phase: 'Phase 2\n60–120 days',
                color: AppColors.accent,
                title: 'Food reintroduction',
                detail:
                    'Gradually replace shake meals with real food. Coach teaches portion control.',
              ),
              _PhaseRow(
                phase: 'Phase 3\n120+ days',
                color: AppColors.success,
                title: 'Maintenance & independence',
                detail:
                    'Member uses products 1x/day only. Attends club for yoga and accountability. Not dependent on products.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: const Text(
            'A good Herbalife coach teaches you to eventually NOT need them. '
            'That\'s what builds trust in India — and that\'s what separates '
            'Vinod\'s club from a typical sales-focused operation.',
            style: TextStyle(
                color: AppColors.textSecondary, fontSize: 13, height: 1.6),
          ),
        ),
      ],
    );
  }
}

class _PhaseRow extends StatelessWidget {
  final String phase;
  final Color color;
  final String title;
  final String detail;

  const _PhaseRow({
    required this.phase,
    required this.color,
    required this.title,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 64,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              phase,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                  height: 1.3),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14)),
                const SizedBox(height: 4),
                Text(detail,
                    style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        height: 1.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Section Header ────────────────────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;

  const _SectionHeader(
      {required this.icon, required this.title, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Text(title,
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: AppColors.textPrimary)),
        ),
      ],
    );
  }
}

// ── Fact Row ──────────────────────────────────────────────────────────────────
class _FactRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _FactRow(
      {required this.icon, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.5)),
          ),
        ],
      ),
    );
  }
}
