import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_logo.dart';
import '../providers/auth_provider.dart';

/// Screen 1: Splash Screen checking Firebase authentication status.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _navigated = false;
  late final DateTime _mountedAt;

  @override
  void initState() {
    super.initState();
    _mountedAt = DateTime.now();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAndNavigate());
  }

  Future<void> _checkAndNavigate() async {
    if (!mounted || _navigated) return;
    final auth = context.read<AuthProvider>();

    if (!auth.isInitialized) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      if (mounted) unawaitedCheck();
      return;
    }

    final elapsed = DateTime.now().difference(_mountedAt);
    const minDuration = Duration(milliseconds: 850);
    if (elapsed < minDuration) {
      await Future<void>.delayed(minDuration - elapsed);
    }

    if (!mounted || _navigated) return;
    _navigated = true;
    context.go(auth.isAuthenticated ? AppRoutes.home : AppRoutes.login);
  }

  void unawaitedCheck() => _checkAndNavigate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.isInitialized && !_navigated) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkAndNavigate());
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            children: [
              const Spacer(),
              const AppLogoBox(size: 74, iconSize: 34, borderRadius: 20),
              const SizedBox(height: 22),
              const Text(
                AppConstants.appName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                AppConstants.appTagline,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const Spacer(),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: AppColors.navyPrimary,
                  backgroundColor: AppColors.borderLight,
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
