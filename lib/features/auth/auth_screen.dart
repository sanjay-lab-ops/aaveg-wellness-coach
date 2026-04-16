import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pinput/pinput.dart';
import 'package:aaveg/core/constants/app_colors.dart';
import 'package:aaveg/core/constants/app_strings.dart';
import 'package:aaveg/core/providers/auth_provider.dart';
import 'package:aaveg/core/services/auth_service.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();

  bool _otpSent = false;
  bool _loading = false;
  String? _verificationId;
  String? _error;
  int _selectedTab = 0; // 0 = Coach, 1 = Member

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _selectedTab = _tabController.index;
        _otpSent = false;
        _error = null;
        _phoneController.clear();
        _otpController.clear();
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  String get _fullPhone {
    final raw = _phoneController.text.trim();
    if (raw.startsWith('+')) return raw;
    return '+91$raw';
  }

  Future<void> _sendOtp() async {
    final phone = _fullPhone;
    if (phone.length < 10) {
      setState(() => _error = 'Enter a valid phone number');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });

    final authService = ref.read(authServiceProvider);
    await authService.sendOtp(
      phone: phone,
      verificationCompleted: (PhoneAuthCredential credential) async {
        // Auto-verification (rare on Android)
        await FirebaseAuth.instance.signInWithCredential(credential);
        if (mounted) context.go('/home');
      },
      verificationFailed: (FirebaseAuthException e) {
        if (mounted) {
          setState(() {
            _loading = false;
            _error = e.message ?? 'Verification failed';
          });
        }
      },
      codeSent: (String verificationId, int? resendToken) {
        if (mounted) {
          setState(() {
            _loading = false;
            _otpSent = true;
            _verificationId = verificationId;
          });
        }
      },
      codeAutoRetrievalTimeout: (String verificationId) {
        _verificationId = verificationId;
      },
    );
  }

  Future<void> _verifyOtp() async {
    if (_verificationId == null) return;
    if (_otpController.text.length != 6) {
      setState(() => _error = 'Enter the 6-digit OTP');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final authService = ref.read(authServiceProvider);
      final credential = await authService.verifyOtp(
        verificationId: _verificationId!,
        smsCode: _otpController.text.trim(),
      );

      final uid = credential.user!.uid;
      final db = FirebaseFirestore.instance;

      // Check if this UID already has a coach document
      final coachSnap = await db.collection('coaches').doc(uid).get();
      final isCoach = coachSnap.exists;

      if (_selectedTab == 0) {
        // Coach tab: if already a coach OR fresh login → allow
        // Only block if they are a pure member (no coach doc AND found in members)
        if (!isCoach) {
          final digits = _fullPhone.replaceAll(RegExp(r'[^\d]'), '');
          final last10 = digits.length >= 10 ? digits.substring(digits.length - 10) : digits;
          final allMembers = await db.collection('members').get();
          final isMember = allMembers.docs.any((doc) {
            final p = (doc.data()['phone'] ?? '').toString().replaceAll(RegExp(r'[^\d]'), '');
            final pl = p.length >= 10 ? p.substring(p.length - 10) : p;
            return pl == last10 && last10.isNotEmpty;
          });
          if (isMember) {
            await FirebaseAuth.instance.signOut();
            if (mounted) setState(() { _loading = false; _error = 'This number is a member. Use the Member tab.'; });
            return;
          }
        }
        await authService.ensureCoachDocument(uid: uid, phone: _fullPhone);
        if (mounted) context.go('/home');
      } else {
        // Member tab: block coaches
        if (isCoach) {
          await FirebaseAuth.instance.signOut();
          if (mounted) setState(() { _loading = false; _error = 'This number is registered as a coach. Use the Coach tab.'; });
          return;
        }

        // Find the member by phone and check status
        final digits = _fullPhone.replaceAll(RegExp(r'[^\d]'), '');
        final last10 = digits.length >= 10 ? digits.substring(digits.length - 10) : digits;
        final allMembers = await db.collection('members').get();
        QueryDocumentSnapshot? memberDoc;
        for (final doc in allMembers.docs) {
          final p = (doc.data() as Map)['phone']?.toString() ?? '';
          final pd = p.replaceAll(RegExp(r'[^\d]'), '');
          final pl = pd.length >= 10 ? pd.substring(pd.length - 10) : pd;
          if (pl == last10 && last10.isNotEmpty) { memberDoc = doc; break; }
        }

        if (memberDoc != null) {
          final memberStatus = (memberDoc.data() as Map)['status'] ?? 'active';
          if (memberStatus == 'pending') {
            if (mounted) context.go('/member-pending');
            return;
          }
        }

        if (mounted) context.go('/member-portal');
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.message ?? 'Invalid OTP';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Something went wrong';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBg,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // Full-screen dark luxury header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 48, 24, 40),
                decoration: const BoxDecoration(
                  gradient: AppColors.luxuryGradient,
                ),
                child: Column(
                  children: [
                    // Logo
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        gradient: AppColors.goldGradient,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: AppColors.gold.withOpacity(0.4), blurRadius: 24, offset: const Offset(0, 8))],
                      ),
                      child: const Center(
                        child: Text('A', style: TextStyle(fontSize: 38, fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      AppStrings.appName,
                      style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1.2),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppStrings.appTagline,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.65), height: 1.4),
                    ),
                    const SizedBox(height: 28),
                    // Feature pills
                    Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                      _featurePill('🍽️ Food Tracking'),
                      _featurePill('💪 Exercise Log'),
                      _featurePill('📊 AI Coach'),
                      _featurePill('⚖️ Weight Progress'),
                    ]),
                  ],
                ),
              ),

              // White card form area
              Container(
                decoration: const BoxDecoration(
                  color: Color(0xFFF2F6F3),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 28),
                    // Tab Bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 3))],
                        ),
                  child: TabBar(
                    controller: _tabController,
                    indicator: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    labelColor: Colors.white,
                    unselectedLabelColor: AppColors.textSecondary,
                    labelStyle: const TextStyle(fontWeight: FontWeight.w600),
                    tabs: const [
                      Tab(text: AppStrings.coachLogin),
                      Tab(text: AppStrings.memberLogin),
                    ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    // Form
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!_otpSent) ...[
                      Text(
                        _selectedTab == 0
                            ? 'Coach Phone Number'
                            : 'Member Phone Number',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 16,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(color: AppColors.cardBorder),
                              borderRadius: BorderRadius.circular(10),
                              color: AppColors.surfaceVariant,
                            ),
                            child: const Text(
                              '+91',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              maxLength: 10,
                              decoration: const InputDecoration(
                                hintText: '9876543210',
                                counterText: '',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _loading ? null : _sendOtp,
                          child: _loading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  AppStrings.sendOtp,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ),
                    ] else ...[
                      // OTP Input
                      const Text(
                        'Enter OTP',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Sent to ${_fullPhone}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Center(
                        child: Pinput(
                          length: 6,
                          controller: _otpController,
                          defaultPinTheme: PinTheme(
                            width: 48,
                            height: 56,
                            textStyle: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                            decoration: BoxDecoration(
                              border:
                                  Border.all(color: AppColors.cardBorder, width: 1.5),
                              borderRadius: BorderRadius.circular(10),
                              color: Colors.white,
                            ),
                          ),
                          focusedPinTheme: PinTheme(
                            width: 48,
                            height: 56,
                            textStyle: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(
                                  color: AppColors.primary, width: 2),
                              borderRadius: BorderRadius.circular(10),
                              color: Colors.white,
                            ),
                          ),
                          onCompleted: (pin) {
                            _otpController.text = pin;
                          },
                        ),
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _loading ? null : _verifyOtp,
                          child: _loading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  AppStrings.verifyOtp,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: TextButton(
                          onPressed: _loading
                              ? null
                              : () {
                                  setState(() {
                                    _otpSent = false;
                                    _otpController.clear();
                                    _error = null;
                                  });
                                },
                          child: const Text(
                            'Change Number',
                            style: TextStyle(color: AppColors.primary),
                          ),
                        ),
                      ),
                      Center(
                        child: TextButton(
                          onPressed: _loading ? null : _sendOtp,
                          child: const Text(
                            'Resend OTP',
                            style: TextStyle(color: AppColors.accent),
                          ),
                        ),
                      ),
                    ],

                    // Error message
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.error.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: AppColors.error.withOpacity(0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline,
                                color: AppColors.error, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _error!,
                                style: const TextStyle(
                                  color: AppColors.error,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 40),
                  ],
                ),
              ),
                  ], // closes white card Column children
                ), // closes white card Column
              ), // closes white card Container
            ],
          ),
        ),
      ),
    );
  }

  Widget _featurePill(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.1),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withOpacity(0.2)),
    ),
    child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)),
  );
}
