import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/authentication/providers/auth_provider.dart';
import '../../features/authentication/screens/login_screen.dart';
import '../../features/authentication/screens/signup_screen.dart';
import '../../features/authentication/screens/splash_screen.dart';
import '../../features/home/screens/home_dashboard_screen.dart';
import '../../features/interview_history/screens/interview_history_screen.dart';
import '../../features/interview_result/screens/interview_result_screen.dart';
import '../../features/interview_setup/screens/interview_setup_screen.dart';
import '../../features/live_interview/screens/live_interview_screen.dart';
import '../../features/profile/screens/account_details_screen.dart';
import '../../features/profile/screens/edit_profile_screen.dart';
import '../../features/profile/screens/privacy_help_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../shared/widgets/app_bottom_nav.dart';

/// Named route paths for all 9 primary screens and profile sub-pages.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String home = '/home';
  static const String history = '/history';
  static const String profile = '/profile';
  static const String setup = '/setup';
  static const String liveInterview = '/live-interview';
  static const String result = '/result/:sessionId';
  static const String editProfile = '/profile/edit';
  static const String accountDetails = '/profile/account';
  static const String privacyHelp = '/profile/privacy-help';

  static String resultPath(String sessionId) => '/result/$sessionId';
}

/// Builds the application's [GoRouter] with authentication route guards.
GoRouter createAppRouter(AuthProvider authProvider) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: authProvider,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final isSplash = location == AppRoutes.splash;
      final isAuthRoute =
          location == AppRoutes.login || location == AppRoutes.signup;

      if (!authProvider.isInitialized) {
        return isSplash ? null : AppRoutes.splash;
      }

      if (isSplash) {
        return null;
      }

      if (!authProvider.isAuthenticated && !isAuthRoute) {
        return AppRoutes.login;
      }

      if (authProvider.isAuthenticated && isAuthRoute) {
        return AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.signup,
        builder: (context, state) => const SignUpScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return Scaffold(
            body: navigationShell,
            bottomNavigationBar: AppBottomNav(
              currentIndex: navigationShell.currentIndex,
              onTap: (index) {
                navigationShell.goBranch(
                  index,
                  initialLocation: index == navigationShell.currentIndex,
                );
              },
            ),
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.history,
                builder: (context, state) => const InterviewHistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.setup,
        builder: (context, state) => const InterviewSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.liveInterview,
        builder: (context, state) {
          final isMockNotice = state.uri.queryParameters['mock'] == '1';
          return LiveInterviewScreen(initialMockNotice: isMockNotice);
        },
      ),
      GoRoute(
        path: AppRoutes.result,
        builder: (context, state) {
          final sessionId = state.pathParameters['sessionId'] ?? '';
          final isMockNotice = state.uri.queryParameters['mock'] == '1';
          return InterviewResultScreen(
            sessionId: sessionId,
            showMockNotice: isMockNotice,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.accountDetails,
        builder: (context, state) => const AccountDetailsScreen(),
      ),
      GoRoute(
        path: AppRoutes.privacyHelp,
        builder: (context, state) => const PrivacyHelpScreen(),
      ),
    ],
  );
}
