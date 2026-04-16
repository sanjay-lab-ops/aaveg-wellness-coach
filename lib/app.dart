import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:aaveg/core/constants/app_colors.dart';
import 'package:aaveg/core/constants/app_strings.dart';
import 'package:aaveg/features/attendance/attendance_screen.dart';
import 'package:aaveg/features/auth/auth_screen.dart';
import 'package:aaveg/features/business/business_dashboard_screen.dart';
import 'package:aaveg/features/home/home_screen.dart';
import 'package:aaveg/features/members/add_member_screen.dart';
import 'package:aaveg/features/members/member_profile_screen.dart';
import 'package:aaveg/features/members/members_list_screen.dart';
import 'package:aaveg/features/nutrition/nutrition_plan_screen.dart';
import 'package:aaveg/features/profile/coach_profile_screen.dart';
import 'package:aaveg/features/splash/splash_screen.dart';
import 'package:aaveg/features/weight_tracking/log_weight_screen.dart';
import 'package:aaveg/features/weight_tracking/weight_history_screen.dart';
import 'package:aaveg/features/trust/coach_credibility_card_screen.dart';
import 'package:aaveg/features/trust/member_success_story_screen.dart';
import 'package:aaveg/features/trust/anti_scam_explainer_screen.dart';
import 'package:aaveg/features/trust/lifestyle_sustain_screen.dart';
import 'package:aaveg/features/onboarding/onboarding_screen.dart';
import 'package:aaveg/features/body_params/body_parameters_screen.dart';
import 'package:aaveg/features/measurements/measurements_screen.dart';
import 'package:aaveg/features/membership/membership_screen.dart';
import 'package:aaveg/features/food_scanner/food_scanner_screen.dart';
import 'package:aaveg/features/whatsapp/whatsapp_reminders_screen.dart';
import 'package:aaveg/features/member_portal/member_portal_screen.dart';
import 'package:aaveg/features/member_portal/member_pending_screen.dart';
import 'package:aaveg/features/member_portal/member_self_setup_screen.dart';
import 'package:aaveg/features/progress_photos/progress_photos_screen.dart';
import 'package:aaveg/features/daily_log/daily_log_screen.dart';

final _router = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(
      path: '/splash',
      builder: (_, __) => const SplashScreen(),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (_, __) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/auth',
      builder: (_, __) => const AuthScreen(),
    ),
    GoRoute(
      path: '/home',
      builder: (_, __) => const HomeScreen(),
      routes: [
        GoRoute(
          path: 'members',
          builder: (_, __) => const MembersListScreen(),
        ),
        GoRoute(
          path: 'attendance',
          builder: (_, __) => const AttendanceScreen(),
        ),
        GoRoute(
          path: 'business',
          builder: (_, __) => const BusinessDashboardScreen(),
        ),
      ],
    ),
    GoRoute(
      path: '/members',
      builder: (_, __) => const MembersListScreen(),
    ),
    GoRoute(
      path: '/add-member',
      builder: (_, __) => const AddMemberScreen(),
    ),
    GoRoute(
      path: '/member/:memberId',
      builder: (_, state) => MemberProfileScreen(
        memberId: state.pathParameters['memberId']!,
      ),
    ),
    GoRoute(
      path: '/log-weight/:memberId/:memberName',
      builder: (_, state) => LogWeightScreen(
        memberId: state.pathParameters['memberId']!,
        memberName: Uri.decodeComponent(state.pathParameters['memberName']!),
      ),
    ),
    GoRoute(
      path: '/attendance',
      builder: (_, __) => const AttendanceScreen(),
    ),
    GoRoute(
      path: '/weight-history/:memberId/:memberName',
      builder: (_, state) => WeightHistoryScreen(
        memberId: state.pathParameters['memberId']!,
        memberName: Uri.decodeComponent(state.pathParameters['memberName']!),
      ),
    ),
    GoRoute(
      path: '/nutrition/:memberId/:memberName',
      builder: (_, state) => NutritionPlanScreen(
        memberId: state.pathParameters['memberId']!,
        memberName: Uri.decodeComponent(state.pathParameters['memberName']!),
      ),
    ),
    GoRoute(
      path: '/business',
      builder: (_, __) => const BusinessDashboardScreen(),
    ),
    GoRoute(
      path: '/profile',
      builder: (_, __) => const CoachProfileScreen(),
    ),
    // Trust / anti-scam features
    GoRoute(
      path: '/trust/credibility',
      builder: (_, __) => const CoachCredibilityCardScreen(),
    ),
    GoRoute(
      path: '/trust/anti-scam',
      builder: (_, __) => const AntiScamExplainerScreen(),
    ),
    GoRoute(
      path: '/trust/lifestyle',
      builder: (_, __) => const LifestyleSustainScreen(),
    ),
    GoRoute(
      path: '/trust/success/:memberId/:memberName',
      builder: (_, state) => MemberSuccessStoryScreen(
        memberId: state.pathParameters['memberId']!,
        memberName: Uri.decodeComponent(state.pathParameters['memberName']!),
      ),
    ),
    GoRoute(
      path: '/body-params/:memberId/:memberName',
      builder: (_, state) => BodyParametersScreen(
        memberId: state.pathParameters['memberId']!,
        memberName: Uri.decodeComponent(state.pathParameters['memberName']!),
      ),
    ),
    GoRoute(
      path: '/measurements/:memberId/:memberName',
      builder: (_, state) => MeasurementsScreen(
        memberId: state.pathParameters['memberId']!,
        memberName: Uri.decodeComponent(state.pathParameters['memberName']!),
      ),
    ),
    GoRoute(
      path: '/membership/:memberId/:memberName',
      builder: (_, state) => MembershipScreen(
        memberId: state.pathParameters['memberId']!,
        memberName: Uri.decodeComponent(state.pathParameters['memberName']!),
      ),
    ),
    GoRoute(
      path: '/food-scanner',
      builder: (_, __) => const FoodScannerScreen(),
    ),
    GoRoute(
      path: '/whatsapp-reminders',
      builder: (_, __) => const WhatsAppRemindersScreen(),
    ),
    GoRoute(
      path: '/member-portal',
      builder: (_, __) => const MemberPortalScreen(),
    ),
    GoRoute(
      path: '/member-pending',
      builder: (_, __) => const MemberPendingScreen(),
    ),
    GoRoute(
      path: '/member-setup',
      builder: (_, __) => const MemberSelfSetupScreen(),
    ),
    GoRoute(
      path: '/progress-photos/:memberId/:memberName',
      builder: (_, state) => ProgressPhotosScreen(
        memberId: state.pathParameters['memberId']!,
        memberName: Uri.decodeComponent(state.pathParameters['memberName']!),
      ),
    ),
    GoRoute(
      path: '/daily-log/:memberId/:memberName',
      builder: (_, state) => DailyLogScreen(
        memberId: state.pathParameters['memberId']!,
        memberName: Uri.decodeComponent(state.pathParameters['memberName']!),
      ),
    ),
  ],
);

class VinodWellnessApp extends ConsumerWidget {
  const VinodWellnessApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      routerConfig: _router,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ),
        fontFamily: 'Poppins',
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.cardBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.primary, width: 2),
          ),
        ),
      ),
    );
  }
}
