import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aaveg/core/constants/app_colors.dart';

// Shown only once on first launch. After completion, flag is saved
// so it never shows again.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const _pages = [
    _OnboardingPage(
      gradient: [Color(0xFF00A651), Color(0xFF007A3A)],
      icon: Icons.self_improvement,
      title: 'Welcome to\nAAVEG',
      subtitle:
          'Your wellness momentum — the complete app for Herbalife wellness coaches in India.\n'
          'Manage your club, track members, and grow your business — all in one place.',
      tag: null,
    ),
    _OnboardingPage(
      gradient: [Color(0xFF1A1A2E), Color(0xFF16213E)],
      icon: Icons.monitor_weight_outlined,
      title: 'Daily Weight\nTracking',
      subtitle:
          'Log every member\'s weight, body fat, measurements, mood and energy each day.\n'
          'Watch their journey unfold with real data — not guesswork.',
      tag: 'For Coach',
    ),
    _OnboardingPage(
      gradient: [Color(0xFF0077B6), Color(0xFF023E8A)],
      icon: Icons.location_on,
      title: 'GPS Shake Club\nAttendance',
      subtitle:
          'Members check in only when they\'re physically at your club.\n'
          'GPS verifies their location. No fake attendance, no manual registers.',
      tag: 'GPS Verified',
    ),
    _OnboardingPage(
      gradient: [Color(0xFFFF6B00), Color(0xFFCC4E00)],
      icon: Icons.notifications_active,
      title: 'You\'re Notified\nWhen They Slip',
      subtitle:
          'If a member skips a day or forgets to log weight, you get an instant alert.\n'
          'One tap sends them a motivation message. Never lose a member to inactivity.',
      tag: 'Smart Alerts',
    ),
    _OnboardingPage(
      gradient: [Color(0xFF6A0572), Color(0xFF3D0040)],
      icon: Icons.verified_user,
      title: 'Beat the\n"Scam" Doubt',
      subtitle:
          'Share your Coach Credibility Card before prospects even ask about products.\n'
          'Show real results. Show your FSSAI license. Let proof do the talking.',
      tag: 'India-First Feature',
    ),
    _OnboardingPage(
      gradient: [Color(0xFF00A651), Color(0xFF4DCA87)],
      icon: Icons.rocket_launch,
      title: 'Let\'s Set Up\nYour Club',
      subtitle:
          'Takes 3 minutes.\n'
          'Enter your club name, set your GPS location, add your FSSAI license, '
          'and add your first member. Your club goes live instantly.',
      tag: null,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_done', true);
    if (mounted) context.go('/auth');
  }

  void _next() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Pages
          PageView.builder(
            controller: _pageController,
            itemCount: _pages.length,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemBuilder: (_, i) => _PageView(page: _pages[i]),
          ),

          // Skip button (top right) — except last page
          if (_currentPage < _pages.length - 1)
            Positioned(
              top: 52,
              right: 20,
              child: TextButton(
                onPressed: _finish,
                child: const Text('Skip',
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w500)),
              ),
            ),

          // Bottom bar: dots + next/done button
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.transparent, Colors.black.withOpacity(0.4)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Dot indicators
                  Row(
                    children: List.generate(
                      _pages.length,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.only(right: 6),
                        width: _currentPage == i ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _currentPage == i
                              ? Colors.white
                              : Colors.white.withOpacity(0.4),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),

                  // Next / Get Started button
                  ElevatedButton(
                    onPressed: _next,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 28, vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
                      elevation: 0,
                    ),
                    child: Text(
                      _currentPage == _pages.length - 1
                          ? 'Set Up My Club'
                          : 'Next',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Single page ───────────────────────────────────────────────────────────────
class _OnboardingPage {
  final List<Color> gradient;
  final IconData icon;
  final String title;
  final String subtitle;
  final String? tag;

  const _OnboardingPage({
    required this.gradient,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tag,
  });
}

class _PageView extends StatelessWidget {
  final _OnboardingPage page;
  const _PageView({required this.page});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: page.gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 80, 32, 160),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tag badge
              if (page.tag != null) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: Colors.white.withOpacity(0.4)),
                  ),
                  child: Text(
                    page.tag!,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5),
                  ),
                ),
                const SizedBox(height: 32),
              ] else
                const SizedBox(height: 60),

              // Icon
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Icon(page.icon, color: Colors.white, size: 44),
              ),
              const SizedBox(height: 36),

              // Title
              Text(
                page.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 20),

              // Subtitle
              Text(
                page.subtitle,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.85),
                  fontSize: 15,
                  height: 1.7,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
