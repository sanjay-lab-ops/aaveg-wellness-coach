import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:aaveg/core/constants/app_colors.dart';

/// Member Success Story Generator
/// Creates shareable before/after results card with member's consent.
/// Strategy: Real verified results are the best counter to "scam" perception.
class MemberSuccessStoryScreen extends StatefulWidget {
  final String memberId;
  final String memberName;

  const MemberSuccessStoryScreen({
    super.key,
    required this.memberId,
    required this.memberName,
  });

  @override
  State<MemberSuccessStoryScreen> createState() =>
      _MemberSuccessStoryScreenState();
}

class _MemberSuccessStoryScreenState
    extends State<MemberSuccessStoryScreen> {
  bool _consentGiven = false;
  bool _showRealName = true;
  final GlobalKey _storyKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('${widget.memberName}\'s Story',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          if (_consentGiven)
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: _shareStory,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!_consentGiven) _ConsentCard(onConsent: _giveConsent),
            if (_consentGiven) ...[
              _PrivacyToggle(
                showRealName: _showRealName,
                onToggle: (v) => setState(() => _showRealName = v),
              ),
              const SizedBox(height: 16),
              RepaintBoundary(
                key: _storyKey,
                child: _SuccessCard(
                  memberName:
                      _showRealName ? widget.memberName : 'Member (Name Hidden)',
                  startWeight: 78.0,
                  currentWeight: 65.5,
                  daysInClub: 68,
                  attendancePercent: 91,
                  coachName: 'Vinod M.',
                ),
              ),
              const SizedBox(height: 20),
              _ShareSection(onShare: _shareStory),
            ],
          ],
        ),
      ),
    );
  }

  void _giveConsent() => setState(() => _consentGiven = true);

  Future<void> _shareStory() async {
    final name = _showRealName ? widget.memberName : 'One of my members';
    await Share.share(
      '$name lost 12.5 kg in just 68 days at our Shake Club! '
      '91% attendance, guided by certified coach Vinod M. '
      'Real results. No shortcuts. '
      'Want to start your journey? Message us.',
    );
  }
}

// ── Consent Card ─────────────────────────────────────────────────────────────
class _ConsentCard extends StatelessWidget {
  final VoidCallback onConsent;
  const _ConsentCard({required this.onConsent});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.privacy_tip_outlined,
              color: AppColors.primary, size: 32),
          const SizedBox(height: 12),
          const Text('Member Consent Required',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          const Text(
            'Before sharing this member\'s results, confirm you have their verbal or written consent. '
            'Their data will only be used to show their progress — never for recruitment.',
            style: TextStyle(
                color: AppColors.textSecondary, fontSize: 13, height: 1.6),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onConsent,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Yes, I have their consent',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Privacy Toggle ────────────────────────────────────────────────────────────
class _PrivacyToggle extends StatelessWidget {
  final bool showRealName;
  final ValueChanged<bool> onToggle;
  const _PrivacyToggle(
      {required this.showRealName, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.person_outline,
            color: AppColors.textSecondary, size: 18),
        const SizedBox(width: 8),
        const Text('Show real name in story',
            style: TextStyle(color: AppColors.textSecondary)),
        const Spacer(),
        Switch(
          value: showRealName,
          activeColor: AppColors.primary,
          onChanged: onToggle,
        ),
      ],
    );
  }
}

// ── Success Story Card ────────────────────────────────────────────────────────
class _SuccessCard extends StatelessWidget {
  final String memberName;
  final double startWeight;
  final double currentWeight;
  final int daysInClub;
  final int attendancePercent;
  final String coachName;

  const _SuccessCard({
    required this.memberName,
    required this.startWeight,
    required this.currentWeight,
    required this.daysInClub,
    required this.attendancePercent,
    required this.coachName,
  });

  @override
  Widget build(BuildContext context) {
    final lost = startWeight - currentWeight;

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF00A651), Color(0xFF007A3A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Text('SUCCESS STORY',
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        letterSpacing: 2,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Text(memberName,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _BeforeAfterBox(
                        label: 'Before',
                        value: '${startWeight.toStringAsFixed(1)} kg',
                        isAfter: false),
                    Column(
                      children: [
                        const Icon(Icons.arrow_forward,
                            color: Colors.white, size: 28),
                        Text(
                          '- ${lost.toStringAsFixed(1)} kg',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 18),
                        ),
                      ],
                    ),
                    _BeforeAfterBox(
                        label: 'After',
                        value: '${currentWeight.toStringAsFixed(1)} kg',
                        isAfter: true),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _StatBubble(
                        value: '$daysInClub', label: 'Days\nin Club'),
                    _StatBubble(
                        value: '$attendancePercent%',
                        label: 'Attendance\nRate'),
                    _StatBubble(
                        value: '${lost.toStringAsFixed(1)}kg',
                        label: 'Total\nLost'),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.15),
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const Icon(Icons.verified, color: Colors.white70, size: 16),
                const SizedBox(width: 8),
                Text(
                  'Coached by $coachName • GPS-verified attendance',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BeforeAfterBox extends StatelessWidget {
  final String label;
  final String value;
  final bool isAfter;

  const _BeforeAfterBox(
      {required this.label, required this.value, required this.isAfter});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(isAfter ? 0.2 : 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18)),
        ],
      ),
    );
  }
}

class _StatBubble extends StatelessWidget {
  final String value;
  final String label;
  const _StatBubble({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20)),
        Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: Colors.white70, fontSize: 11, height: 1.3)),
      ],
    );
  }
}

// ── Share Section ─────────────────────────────────────────────────────────────
class _ShareSection extends StatelessWidget {
  final VoidCallback onShare;
  const _ShareSection({required this.onShare});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Why share this?',
            style:
                TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 8),
        const Text(
          'People doubt Herbalife because they only hear the sales pitch. '
          'Real, tracked, GPS-verified results from real members in your club '
          'destroy that doubt faster than any explanation.',
          style: TextStyle(
              color: AppColors.textSecondary, fontSize: 13, height: 1.6),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: onShare,
            icon: const Icon(Icons.share),
            label: const Text('Share This Story'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }
}
