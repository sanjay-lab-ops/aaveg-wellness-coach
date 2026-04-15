import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:aaveg/core/constants/app_colors.dart';

/// Shareable Coach Credibility Card
/// Strategy: Vinod shares this BEFORE anyone asks about Herbalife.
/// It positions him as a certified coach, not an MLM salesperson.
class CoachCredibilityCardScreen extends StatefulWidget {
  const CoachCredibilityCardScreen({super.key});

  @override
  State<CoachCredibilityCardScreen> createState() =>
      _CoachCredibilityCardScreenState();
}

class _CoachCredibilityCardScreenState
    extends State<CoachCredibilityCardScreen> {
  final GlobalKey _cardKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Coach Card',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _shareCard,
            tooltip: 'Share to WhatsApp',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const _InfoBanner(),
            const SizedBox(height: 16),
            RepaintBoundary(
              key: _cardKey,
              child: const _CredibilityCard(),
            ),
            const SizedBox(height: 24),
            _ShareButtons(onShare: _shareCard),
          ],
        ),
      ),
    );
  }

  Future<void> _shareCard() async {
    try {
      final boundary = _cardKey.currentContext!.findRenderObject()
          as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/coach_card.png');
      await file.writeAsBytes(byteData.buffer.asUint8List());

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Hi! I am a certified Wellness Coach running a Shake Club. '
            'I have helped ${_ImpactNumbers.membersHelped}+ people lose weight. '
            'No sales pitch — just real results. DM me to know more.',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not share card. Try again.')),
        );
      }
    }
  }
}

class _ImpactNumbers {
  static const membersHelped = 24;
  static const kgLostTotal = 186;
  static const yearsExperience = 3;
  static const clubSessions = 312;
}

// ── Info Banner ──────────────────────────────────────────────────────────────
class _InfoBanner extends StatelessWidget {
  const _InfoBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.info.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.info.withOpacity(0.3)),
      ),
      child: Row(
        children: const [
          Icon(Icons.tips_and_updates, color: AppColors.info, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Share this card on WhatsApp BEFORE mentioning any products. '
              'Let your credentials speak first.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

// ── The Credibility Card ─────────────────────────────────────────────────────
class _CredibilityCard extends StatelessWidget {
  const _CredibilityCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          _CardHeader(),
          const _CardDivider(),
          _CertificationsRow(),
          const _CardDivider(),
          _ImpactRow(),
          const _CardDivider(),
          _LicenseRow(),
          const SizedBox(height: 16),
          _CardFooter(),
        ],
      ),
    );
  }
}

class _CardHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: const Center(
              child: Text('V',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Vinod M.',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  children: [
                    _TagChip('Wellness Coach'),
                    _TagChip('Yoga Instructor'),
                    _TagChip('Nutritionist'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String label;
  const _TagChip(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withOpacity(0.5)),
      ),
      child: Text(label,
          style: const TextStyle(
              color: AppColors.primaryLight,
              fontSize: 10,
              fontWeight: FontWeight.w600)),
    );
  }
}

class _CardDivider extends StatelessWidget {
  const _CardDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
        color: Colors.white.withOpacity(0.08), height: 1, thickness: 1);
  }
}

class _CertificationsRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('CERTIFICATIONS',
              style: TextStyle(
                  color: Colors.white54,
                  fontSize: 10,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Row(
            children: [
              _CertBadge(icon: Icons.self_improvement, label: 'Yoga\nInstructor'),
              const SizedBox(width: 12),
              _CertBadge(icon: Icons.restaurant, label: 'Nutrition\nCoach'),
              const SizedBox(width: 12),
              _CertBadge(icon: Icons.verified, label: 'FSSAI\nLicensed'),
              const SizedBox(width: 12),
              _CertBadge(
                  icon: Icons.fitness_center, label: '${_ImpactNumbers.yearsExperience}+ Yrs\nExperience'),
            ],
          ),
        ],
      ),
    );
  }
}

class _CertBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  const _CertBadge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primaryLight, size: 22),
          ),
          const SizedBox(height: 6),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white70, fontSize: 10, height: 1.3)),
        ],
      ),
    );
  }
}

class _ImpactRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('REAL RESULTS',
              style: TextStyle(
                  color: Colors.white54,
                  fontSize: 10,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Row(
            children: [
              _ImpactStat(
                value: '${_ImpactNumbers.membersHelped}+',
                label: 'Members\nHelped',
              ),
              _ImpactStat(
                value: '${_ImpactNumbers.kgLostTotal} kg',
                label: 'Total Weight\nLost',
              ),
              _ImpactStat(
                value: '${_ImpactNumbers.clubSessions}+',
                label: 'Club\nSessions',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ImpactStat extends StatelessWidget {
  final String value;
  final String label;
  const _ImpactStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: const TextStyle(
                  color: AppColors.primaryLight,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54, fontSize: 11, height: 1.3)),
        ],
      ),
    );
  }
}

class _LicenseRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          const Icon(Icons.verified_user, color: AppColors.success, size: 18),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'FSSAI Licensed Food Business • License No: 11224999000123',
              style: TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.success.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.success.withOpacity(0.5)),
            ),
            child: const Text('VALID',
                style: TextStyle(
                    color: AppColors.success,
                    fontSize: 10,
                    fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

class _CardFooter extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.1),
        borderRadius:
            const BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      child: Row(
        children: [
          const Icon(Icons.location_on, color: AppColors.primaryLight, size: 16),
          const SizedBox(width: 6),
          const Text('Shake Club, Bangalore',
              style: TextStyle(color: Colors.white70, fontSize: 12)),
          const Spacer(),
          const Icon(Icons.phone, color: AppColors.primaryLight, size: 16),
          const SizedBox(width: 6),
          const Text('+91 98765 43210',
              style: TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }
}

// ── Share Buttons ─────────────────────────────────────────────────────────────
class _ShareButtons extends StatelessWidget {
  final VoidCallback onShare;
  const _ShareButtons({required this.onShare});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Share your credibility',
            style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: AppColors.textPrimary)),
        const SizedBox(height: 4),
        const Text(
          'Send this BEFORE someone asks about products or price. '
          'Let them see you as a coach first.',
          style: TextStyle(
              color: AppColors.textSecondary, fontSize: 13, height: 1.5),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _ShareBtn(
                icon: Icons.chat,
                label: 'Share on WhatsApp',
                color: const Color(0xFF25D366),
                onTap: onShare,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ShareBtn(
                icon: Icons.download,
                label: 'Save Image',
                color: AppColors.info,
                onTap: onShare,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ShareBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ShareBtn(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label, style: const TextStyle(fontSize: 13)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
