import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/state_views.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../home/providers/interview_history_provider.dart';
import '../providers/live_interview_provider.dart';

/// Screen 6: Live AI Interview Screen with step-by-step question & answer flow.
class LiveInterviewScreen extends StatefulWidget {
  const LiveInterviewScreen({
    super.key,
    this.initialMockNotice = false,
  });

  final bool initialMockNotice;

  @override
  State<LiveInterviewScreen> createState() => _LiveInterviewScreenState();
}

class _LiveInterviewScreenState extends State<LiveInterviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _answerController = TextEditingController();
  int _syncedQuestionIndex = -1;

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  void _syncControllerWithQuestion(LiveInterviewProvider live) {
    if (_syncedQuestionIndex != live.currentIndex) {
      _syncedQuestionIndex = live.currentIndex;
      final draft = live.draftForCurrentQuestion();
      _answerController.value = TextEditingValue(
        text: draft,
        selection: TextSelection.collapsed(offset: draft.length),
      );
    }
  }

  Future<void> _confirmExit() async {
    final live = context.read<LiveInterviewProvider>();
    if (live.isSubmitting) return;

    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Exit Interview?',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          content: const Text(
            'Your current interview is still in progress. Are you sure you want to leave before finishing?',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Continue Interview'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.navyPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Exit'),
            ),
          ],
        );
      },
    );

    if (shouldExit == true && mounted) {
      live.abandonSession();
      context.go(AppRoutes.home);
    }
  }

  Future<void> _submitAnswer() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final live = context.read<LiveInterviewProvider>();
    final completedSessionId =
        await live.submitCurrentAnswer(_answerController.text);

    if (!mounted) return;
    if (completedSessionId != null) {
      final uid = context.read<AuthProvider>().firebaseUser?.uid;
      if (uid != null) {
        await context
            .read<InterviewHistoryProvider>()
            .loadHistory(uid, force: true);
      }
      if (!mounted) return;
      final mockParam = live.isMockAiMode ? '?mock=1' : '';
      live.abandonSession();
      context.go('${AppRoutes.resultPath(completedSessionId)}$mockParam');
    } else if (live.errorMessage == null) {
      _formKey.currentState?.reset();
      _syncControllerWithQuestion(live);
    }
  }

  @override
  Widget build(BuildContext context) {
    final live = context.watch<LiveInterviewProvider>();
    _syncControllerWithQuestion(live);

    if (!live.hasActiveSession) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: EmptyStateView(
              icon: Icons.quiz_outlined,
              title: 'No active interview session',
              subtitle:
                  'Configure a sector, role, and difficulty to start a new AI mock interview.',
              actionLabel: 'Setup Mock Interview',
              onAction: () => context.go(AppRoutes.setup),
            ),
          ),
        ),
      );
    }

    final session = live.session!;
    final question = live.currentQuestion!;
    final roleName = live.role?.roleName ?? session.roleId;
    final showMockNotice = widget.initialMockNotice || live.isMockAiMode;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _confirmExit();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              // Top header + progress bar
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Material(
                          color: AppColors.surface,
                          shape: const CircleBorder(
                            side: BorderSide(color: AppColors.border),
                          ),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: live.isSubmitting ? null : _confirmExit,
                            child: const SizedBox(
                              width: 42,
                              height: 42,
                              child: Icon(
                                Icons.close_rounded,
                                size: 20,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'Question ${question.questionNumber} of ${live.totalQuestions}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        const SizedBox(width: 42),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: live.progress,
                        minHeight: 6,
                        backgroundColor: AppColors.warmSurfaceAlt,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.navyPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Body
              Expanded(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
                    children: [
                      // Role • Difficulty badge
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.blueTint,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '$roleName • ${session.difficultyLevel}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navyPrimary,
                            ),
                          ),
                        ),
                      ),

                      if (showMockNotice) ...[
                        const SizedBox(height: 12),
                        const MockAiNoticeBanner(),
                      ],

                      const SizedBox(height: 14),

                      // AI Question Card
                      Container(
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
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: const BoxDecoration(
                                    color: AppColors.navyPrimary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.smart_toy_outlined,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Text(
                                  'AI Interviewer',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              question.questionText,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      const Text(
                        'Your Answer',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),

                      TextFormField(
                        controller: _answerController,
                        enabled: !live.isSubmitting,
                        minLines: 8,
                        maxLines: 14,
                        textAlignVertical: TextAlignVertical.top,
                        validator: AppValidators.validateAnswer,
                        onChanged: live.updateDraftAnswer,
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.textPrimary,
                          height: 1.45,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Type your answer clearly here...',
                          alignLabelWithHint: true,
                        ),
                      ),

                      if (live.errorMessage != null) ...[
                        const SizedBox(height: 14),
                        ErrorBanner(
                          message: live.errorMessage!,
                          onRetry: _submitAnswer,
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Submit Button
              Container(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  border: Border(
                    top: BorderSide(color: AppColors.borderLight),
                  ),
                ),
                child: PrimaryButton(
                  label: live.isSubmitting
                      ? (live.isLastQuestion
                          ? 'Generating Final Report...'
                          : 'Evaluating Answer...')
                      : (live.isLastQuestion
                          ? 'Submit & Finish Interview'
                          : 'Submit & Next Question'),
                  isLoading: live.isSubmitting,
                  onPressed: _submitAnswer,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
