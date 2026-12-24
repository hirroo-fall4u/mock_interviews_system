import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../models/interview_result_bundle.dart';
import '../../../services/firestore_service.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/score_badge.dart';
import '../../../shared/widgets/state_views.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../live_interview/providers/live_interview_provider.dart';

/// Screen 7: Interview Result Screen displaying score, stats, summary, and review cards.
class InterviewResultScreen extends StatefulWidget {
  const InterviewResultScreen({
    super.key,
    required this.sessionId,
    this.showMockNotice = false,
  });

  final String sessionId;
  final bool showMockNotice;

  @override
  State<InterviewResultScreen> createState() => _InterviewResultScreenState();
}

class _InterviewResultScreenState extends State<InterviewResultScreen> {
  final _firestore = FirestoreService();

  InterviewResultBundle? _bundle;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadResult();
  }

  Future<void> _loadResult() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _firestore.getSessionResultBundle(widget.sessionId);
      if (!mounted) return;
      setState(() {
        _bundle = result;
        if (result == null) {
          _errorMessage = 'Interview result could not be found.';
        }
      });
      if (result != null) {
        final uid = context.read<AuthProvider>().firebaseUser?.uid;
        if (uid != null) {
          await context
              .read<LiveInterviewProvider>()
              .clearSavedSessionIfMatches(uid, widget.sessionId);
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = AppValidators.friendlyError(e);
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            // Deep navy header bar matching Home Dashboard and Interview History
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.navyPrimary,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                  child: Row(
                    children: [
                      Material(
                        color: AppColors.surface,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () {
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go(AppRoutes.home);
                            }
                          },
                          child: const Tooltip(
                            message: 'Back',
                            child: SizedBox(
                              width: 42,
                              height: 42,
                              child: Icon(
                                Icons.arrow_back_rounded,
                                size: 21,
                                color: AppColors.navyPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const Expanded(
                        child: Text(
                          'Interview Result',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                      const SizedBox(width: 42),
                    ],
                  ),
                ),
              ),
            ),

            // Body
            Expanded(
              child: _buildBody(context),
            ),

            // Bottom CTA
            Container(
              decoration: const BoxDecoration(
                color: AppColors.background,
                border: Border(
                  top: BorderSide(color: AppColors.borderLight),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
                  child: PrimaryButton(
                    label: 'Back to Home',
                    onPressed: () => context.go(AppRoutes.home),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return const LoadingView(message: 'Loading your interview report...');
    }

    if (_errorMessage != null || _bundle == null) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ErrorBanner(
              message: _errorMessage ?? 'Unable to load result.',
              onRetry: _loadResult,
            ),
          ],
        ),
      );
    }

    final bundle = _bundle!;
    final history = bundle.history;
    final overall = bundle.overallFeedback;
    final totalQuestions =
        history?.totalQuestions ?? bundle.session.totalQuestions;
    final correctAnswers = history?.correctAnswers ??
        bundle.reviews
            .where((r) =>
                (r.feedback?.score ?? 0) >= AppConstants.passingQuestionScore)
            .length;
    final wrongAnswers =
        history?.incorrectAnswers ?? (totalQuestions - correctAnswers);
    final overallScore =
        history?.totalScore ?? bundle.session.overallScore;

    final isMockReport = widget.showMockNotice ||
        (overall?.overallSummary?.startsWith('[Mock AI Evaluation]') ?? false);

    final screenWidth = MediaQuery.sizeOf(context).width;
    final reviewCardWidth = (screenWidth * 0.84).clamp(280.0, 390.0);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
      children: [
        if (isMockReport) ...[
          const MockAiNoticeBanner(),
          const SizedBox(height: 14),
        ],

        // Section 1: Overall Score & Stats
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Overall Score',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${overallScore.toStringAsFixed(1)} / 10',
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.6,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.blueTint,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${bundle.displayRoleName} • ${bundle.session.difficultyLevel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navyPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _ResultStatBox(
                      label: 'Total\nQuestions',
                      value: '$totalQuestions',
                      bgColor: AppColors.warmSurface,
                      textColor: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ResultStatBox(
                      label: 'Correct\nAnswers',
                      value: '$correctAnswers',
                      bgColor: AppColors.successBg,
                      textColor: AppColors.successText,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ResultStatBox(
                      label: 'Wrong\nAnswers',
                      value: '$wrongAnswers',
                      bgColor: AppColors.errorBg,
                      textColor: AppColors.errorText,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Section 2: Overall AI Performance Summary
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
              const Row(
                children: [
                  Icon(
                    Icons.auto_awesome_outlined,
                    size: 20,
                    color: AppColors.navyPrimary,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Overall AI Performance Summary',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _SummarySection(
                title: 'Strengths',
                titleColor: AppColors.successText,
                body: overall?.strengths ?? 'Evaluation summary not available.',
              ),
              const SizedBox(height: 12),
              _SummarySection(
                title: 'Weaknesses',
                titleColor: AppColors.navyPrimary,
                body: overall?.weaknesses ?? 'No weaknesses recorded.',
              ),
              const SizedBox(height: 12),
              _SummarySection(
                title: 'Improvement Tips',
                titleColor: AppColors.accentBlue,
                body: overall?.suggestions ?? 'No suggestions recorded.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Section 3: Question-by-Question Review
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'Question-by-Question Review',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${bundle.reviews.length} cards →',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (bundle.reviews.isEmpty)
          const EmptyStateView(
            icon: Icons.help_outline_rounded,
            title: 'No questions recorded',
            subtitle: 'Question-level feedback was not found for this session.',
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < bundle.reviews.length; i++) ...[
                    SizedBox(
                      width: reviewCardWidth,
                      child: _QuestionReviewCard(item: bundle.reviews[i]),
                    ),
                    if (i != bundle.reviews.length - 1)
                      const SizedBox(width: 12),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ResultStatBox extends StatelessWidget {
  const _ResultStatBox({
    required this.label,
    required this.value,
    required this.bgColor,
    required this.textColor,
  });

  final String label;
  final String value;
  final Color bgColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor == AppColors.textPrimary
                  ? AppColors.textSecondary
                  : textColor,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: textColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummarySection extends StatelessWidget {
  const _SummarySection({
    required this.title,
    required this.titleColor,
    required this.body,
  });

  final String title;
  final Color titleColor;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: titleColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          body,
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textPrimary,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _QuestionReviewCard extends StatelessWidget {
  const _QuestionReviewCard({required this.item});

  final QuestionReviewItem item;

  @override
  Widget build(BuildContext context) {
    final fb = item.feedback;
    final score = fb?.score ?? 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  '${item.question.questionNumber}. ${item.question.questionText}',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.38,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ScoreBadge(score: score, spacedSlash: true),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Your Submitted Answer',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            item.answer?.answerText ?? 'No answer submitted.',
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textPrimary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),

          // Ideal Answer warm box
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: AppColors.warmSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 16,
                      color: AppColors.successText,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Ideal Answer',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.successText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  fb?.idealAnswer ?? 'Not available.',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textPrimary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 12),

          const Text(
            'AI Feedback',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          _InlineFeedbackLine(
            label: 'Strengths: ',
            value: fb?.strengths ?? '—',
          ),
          const SizedBox(height: 4),
          _InlineFeedbackLine(
            label: 'Weaknesses: ',
            value: fb?.weaknesses ?? '—',
          ),
          const SizedBox(height: 4),
          _InlineFeedbackLine(
            label: 'Suggestion: ',
            value: fb?.suggestions ?? '—',
          ),
        ],
      ),
    );
  }
}

class _InlineFeedbackLine extends StatelessWidget {
  const _InlineFeedbackLine({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(
          fontSize: 13,
          color: AppColors.textSecondary,
          height: 1.4,
        ),
        children: [
          TextSpan(
            text: label,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          TextSpan(text: value),
        ],
      ),
    );
  }
}
