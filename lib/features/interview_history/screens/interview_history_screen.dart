import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../models/interview_result_bundle.dart';
import '../../../shared/widgets/category_pill.dart';
import '../../../shared/widgets/score_badge.dart';
import '../../../shared/widgets/state_views.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../home/providers/interview_history_provider.dart';

/// Screen 8: Interview History Screen displaying all completed user interviews.
class InterviewHistoryScreen extends StatefulWidget {
  const InterviewHistoryScreen({super.key});

  @override
  State<InterviewHistoryScreen> createState() => _InterviewHistoryScreenState();
}

class _InterviewHistoryScreenState extends State<InterviewHistoryScreen> {
  String? _loadedUid;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final uid = context.read<AuthProvider>().firebaseUser?.uid;
    if (uid != null && _loadedUid != uid) {
      _loadedUid = uid;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<InterviewHistoryProvider>().loadHistory(uid);
        }
      });
    }
  }

  Future<void> _refresh() async {
    final uid = context.read<AuthProvider>().firebaseUser?.uid;
    if (uid == null) return;
    await context.read<InterviewHistoryProvider>().loadHistory(uid, force: true);
  }

  Future<void> _confirmDelete(InterviewHistorySummary item) async {
    final date = item.session.completedAt ?? item.history.generatedAt;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Delete Interview?',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          content: Text(
            'Are you sure you want to permanently delete your ${item.displayRoleName} interview from ${AppFormatters.shortDate(date)}?',
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.errorText,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final error =
        await context.read<InterviewHistoryProvider>().deleteInterview(item);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error ?? 'Interview deleted successfully.',
        ),
        backgroundColor:
            error != null ? AppColors.errorText : AppColors.navyPrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final history = context.watch<InterviewHistoryProvider>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            // Deep navy header bar matching Home Dashboard
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.navyPrimary,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
              ),
              child: const SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 18, 20, 22),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Interview History',
                      style: TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Unchanged interview history content
            Expanded(
              child: RefreshIndicator(
                color: AppColors.navyPrimary,
                onRefresh: _refresh,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                  children: [
                    if (history.errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: ErrorBanner(
                          message: history.errorMessage!,
                          onRetry: _refresh,
                        ),
                      ),

                    if (history.isLoading && history.items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: LoadingView(message: 'Loading interview history...'),
                      )
                    else if (history.items.isEmpty)
                      EmptyStateView(
                        icon: Icons.history_rounded,
                        title: 'No interview history yet',
                        subtitle:
                            'Your completed mock interviews, scores, and AI summaries will appear here.',
                        actionLabel: 'Start Mock Interview',
                        onAction: () => context.push(AppRoutes.setup),
                      )
                    else
                      ...history.items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _HistoryCard(
                            item: item,
                            isDeleting: history
                                .isDeletingSession(item.session.sessionId),
                            onTap: () => context.push(
                              AppRoutes.resultPath(item.session.sessionId),
                            ),
                            onDelete: () => _confirmDelete(item),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.item,
    required this.isDeleting,
    required this.onTap,
    required this.onDelete,
  });

  final InterviewHistorySummary item;
  final bool isDeleting;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final sectorMeta = sectorOptionForName(item.displaySectorName);
    final date = item.session.completedAt ?? item.history.generatedAt;
    final summaryText = item.overallFeedback?.overallSummary ??
        item.overallFeedback?.strengths ??
        'View full question-by-question feedback and score breakdown.';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.displayRoleName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          CategoryPill(label: sectorMeta.displayLabel),
                          Text(
                            AppFormatters.shortDate(date),
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          DifficultyPill(label: item.session.difficultyLevel),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: AppColors.errorBg,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: isDeleting ? null : onDelete,
                    child: Tooltip(
                      message: 'Delete interview',
                      child: SizedBox(
                        width: 34,
                        height: 34,
                        child: isDeleting
                            ? const Padding(
                                padding: EdgeInsets.all(8),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.errorText,
                                ),
                              )
                            : const Icon(
                                Icons.delete_outline_rounded,
                                size: 19,
                                color: AppColors.errorText,
                              ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Score & stats strip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.warmSurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  ScoreBadge(score: item.history.totalScore),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text(
                          'Total: ${item.history.totalQuestions}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          'Correct: ${item.history.correctAnswers}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.successText,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          'Wrong: ${item.history.incorrectAnswers}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.navyPrimary,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            Text(
              summaryText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
