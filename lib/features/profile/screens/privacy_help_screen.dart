import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';

/// Sub-screen explaining data privacy and interview preparation help.
class PrivacyHelpScreen extends StatelessWidget {
  const PrivacyHelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Privacy & Help',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: const [
            _InfoCard(
              icon: Icons.lock_outline_rounded,
              title: 'Data & Privacy',
              body:
                  'Your profile, interview sessions, submitted answers, and AI evaluations are stored securely in Cloud Firestore under your authenticated Firebase account. Passwords are handled exclusively by Firebase Authentication.',
            ),
            SizedBox(height: 14),
            _InfoCard(
              icon: Icons.auto_awesome_outlined,
              title: 'AI Evaluations',
              body:
                  'Questions and feedback are generated using Gemini via Firebase AI Logic (${AppConstants.geminiModel}). If live AI Logic is unavailable, a clearly labeled offline fallback mode lets you keep testing the full workflow.',
            ),
            SizedBox(height: 14),
            _InfoCard(
              icon: Icons.support_agent_rounded,
              title: 'Tips & Support',
              body:
                  'For the best feedback quality, explain your reasoning step-by-step, include concrete examples or metrics, and review the Ideal Answer card after each completed interview.',
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppColors.accentBlue),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
