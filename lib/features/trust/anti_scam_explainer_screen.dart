import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:aaveg/core/constants/app_colors.dart';

/// Anti-Scam Explainer Screen
/// When a prospect says "Herbalife is an MLM scam", coach can:
/// 1. Show them this screen directly on their phone
/// 2. Share the explainer card via WhatsApp
/// Strategy: Be transparent, not defensive. Show proof, not arguments.
class AntiScamExplainerScreen extends StatelessWidget {
  const AntiScamExplainerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('How Our Club Works',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => _share(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _HeroCard(),
            const SizedBox(height: 20),
            const _SectionTitle('What You Pay For'),
            _WhatYouPayCard(),
            const SizedBox(height: 20),
            const _SectionTitle('What You Get'),
            _WhatYouGetCard(),
            const SizedBox(height: 20),
            const _SectionTitle('Honest Answers to Tough Questions'),
            _QASection(),
            const SizedBox(height: 20),
            _ShareCard(onShare: () => _share(context)),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  void _share(BuildContext context) {
    Share.share(
      'Thinking our club is a scam? Here\'s the truth:\n\n'
      '✅ You ONLY pay for the nutrition products you consume\n'
      '✅ No joining fee, no recruitment required\n'
      '✅ FSSAI licensed food business\n'
      '✅ Certified coach with 3+ years experience\n'
      '✅ 24+ members have lost weight here — tracked & verified\n\n'
      'Come visit the club once. No pressure, no sales pitch. '
      'Just see for yourself.',
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(text,
          style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: AppColors.textPrimary)),
    );
  }
}

// ── Hero ─────────────────────────────────────────────────────────────────────
class _HeroCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Text('We understand your concern.',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18)),
          SizedBox(height: 8),
          Text(
            'Many people have heard negative things about Herbalife. '
            'We don\'t ask you to trust us — we ask you to look at our results, '
            'our license, and our members before making a judgment.',
            style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.6),
          ),
        ],
      ),
    );
  }
}

// ── What You Pay For ──────────────────────────────────────────────────────────
class _WhatYouPayCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _InfoCard(
      items: [
        _InfoItem(
          icon: Icons.blender,
          color: AppColors.primary,
          title: 'Only the nutrition products',
          subtitle:
              'Formula 1 shake, Aloe Vera, Herbal Tea — actual food products with FSSAI approval',
        ),
        _InfoItem(
          icon: Icons.block,
          color: AppColors.error,
          title: 'No joining fee',
          subtitle: 'You don\'t pay to join the club. Zero.',
        ),
        _InfoItem(
          icon: Icons.block,
          color: AppColors.error,
          title: 'No recruitment required',
          subtitle:
              'You are a member, not a distributor. You never have to sell anything to anyone.',
        ),
        _InfoItem(
          icon: Icons.block,
          color: AppColors.error,
          title: 'No upline commission from your health',
          subtitle:
              'Yes, your coach earns from product sales — just like a pharmacist earns when you buy medicine. That\'s normal business.',
        ),
      ],
    );
  }
}

// ── What You Get ─────────────────────────────────────────────────────────────
class _WhatYouGetCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _InfoCard(
      items: [
        _InfoItem(
          icon: Icons.monitor_weight,
          color: AppColors.success,
          title: 'Daily weight tracking',
          subtitle: 'Your progress recorded every day, visible in this app',
        ),
        _InfoItem(
          icon: Icons.self_improvement,
          color: AppColors.success,
          title: 'Yoga + wellness sessions',
          subtitle: 'Certified yoga instructor guides morning sessions',
        ),
        _InfoItem(
          icon: Icons.restaurant_menu,
          color: AppColors.success,
          title: 'Personalized nutrition plan',
          subtitle: 'Not one-size-fits-all. Your plan based on your body.',
        ),
        _InfoItem(
          icon: Icons.notifications_active,
          color: AppColors.success,
          title: 'Coach checks on you daily',
          subtitle:
              'If you miss a day, your coach notices and reaches out. That\'s real accountability.',
        ),
        _InfoItem(
          icon: Icons.verified_user,
          color: AppColors.success,
          title: 'GPS-verified attendance record',
          subtitle:
              'Your entire journey is tracked. You always know exactly what you\'ve achieved.',
        ),
      ],
    );
  }
}

// ── Q&A ──────────────────────────────────────────────────────────────────────
class _QASection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: const [
        _QATile(
          question: '"Is Herbalife an MLM scam?"',
          answer:
              'Herbalife is a direct selling company — legal in India, regulated by IDSA. '
              'Our club is different: we don\'t ask you to sell or recruit. '
              'We are a wellness club, not a recruitment drive.',
        ),
        SizedBox(height: 10),
        _QATile(
          question: '"Will I get my money back if it doesn\'t work?"',
          answer:
              'Results depend on consistency. We track your attendance and weight '
              'every single day in this app. If you attend and follow the plan, '
              'you will see results. That\'s why we show you real member data.',
        ),
        SizedBox(height: 10),
        _QATile(
          question: '"Will you pressure me to join your team?"',
          answer:
              'Never. You are a client, not a recruit. If someday you want to become '
              'a coach yourself, that is your choice — we will never push it.',
        ),
        SizedBox(height: 10),
        _QATile(
          question: '"Are the products safe?"',
          answer:
              'Yes. All products are FSSAI approved for India. Our club holds '
              'a food business license. You can see it in our coach profile.',
        ),
      ],
    );
  }
}

class _QATile extends StatefulWidget {
  final String question;
  final String answer;
  const _QATile({required this.question, required this.answer});

  @override
  State<_QATile> createState() => _QATileState();
}

class _QATileState extends State<_QATile> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          ListTile(
            title: Text(widget.question,
                style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: AppColors.textPrimary)),
            trailing: Icon(
                _open ? Icons.expand_less : Icons.expand_more,
                color: AppColors.primary),
            onTap: () => setState(() => _open = !_open),
          ),
          if (_open)
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Text(
                widget.answer,
                style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.6),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Reusable Info Card ────────────────────────────────────────────────────────
class _InfoCard extends StatelessWidget {
  final List<_InfoItem> items;
  const _InfoCard({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        children: items
            .map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: item.color.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(item.icon, color: item.color, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14)),
                            const SizedBox(height: 2),
                            Text(item.subtitle,
                                style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                    height: 1.5)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ))
            .toList(),
      ),
    );
  }
}

class _InfoItem {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  const _InfoItem(
      {required this.icon,
      required this.color,
      required this.title,
      required this.subtitle});
}

// ── Share Card ────────────────────────────────────────────────────────────────
class _ShareCard extends StatelessWidget {
  final VoidCallback onShare;
  const _ShareCard({required this.onShare});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF25D366).withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: const Color(0xFF25D366).withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Send this to someone who is doubtful',
              style:
                  TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 6),
          const Text(
            'Instead of trying to explain Herbalife, share this page. '
            'Let them read it calmly, without sales pressure.',
            style: TextStyle(
                color: AppColors.textSecondary, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onShare,
              icon: const Icon(Icons.chat),
              label: const Text('Share on WhatsApp'),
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
      ),
    );
  }
}
